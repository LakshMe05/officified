import 'dart:async';
import 'package:logger/logger.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../main.dart' show supabase;

class NotificationService {
  final logger = Logger();
  RealtimeChannel? _notificationsChannel;
  final _unreadCountController = StreamController<int>.broadcast();
  
  /// Check if the current user has staff role
  Future<bool> checkIfUserIsStaff() async {
    final currentUser = supabase.auth.currentUser;
    if (currentUser == null) {
      return false;
    }

    try {
      final response = await supabase
          .from('profiles')
          .select('role')
          .eq('user_id', currentUser.id)
          .maybeSingle();
      
      return (response != null) && (response['role'] == 'Staff');
    } catch (e) {
      logger.e('Error checking user role: $e');
      return false;
    }
  }

  /// Get all notifications for the current user
  Future<List<Map<String, dynamic>>> getNotifications() async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      logger.w('Cannot get notifications: No user logged in');
      return [];
    }

    try {
      // Add a small delay to ensure auth is fully established
      await Future.delayed(const Duration(milliseconds: 300));
      
      logger.i('Fetching notifications for user: ${user.id}');
      
      // Direct raw query first to check if the table exists and is accessible
      try {
        final testQuery = await supabase.rpc('get_table_row_count', params: {'table_name': 'notifications'});
        logger.i('Notifications table row count: $testQuery');
      } catch (e) {
        logger.w('Table check failed: $e - This is only a test and can be ignored if the RPC doesn\'t exist');
      }
      
      final response = await supabase
          .from('notifications')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false);
      
      logger.i('Fetched ${response.length} notifications');
      
      // Log the response for debugging
      if (response.isNotEmpty) {
        logger.i('First notification: ${response[0]}');
      } else {
        logger.i('No notifications found for user: ${user.id}');
        // Try to fetch a single notification without filters to test access
        try {
          final testResponse = await supabase
              .from('notifications')
              .select()
              .limit(1);
          logger.i('Test notification fetch result: ${testResponse.length} items');
        } catch (e) {
          logger.w('Test notification fetch failed: $e');
        }
      }

      // Update unread count
      _updateUnreadCountFromNotifications(List<Map<String, dynamic>>.from(response));

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      logger.e('Error getting notifications: $e', stackTrace: StackTrace.current);
      // Return empty list instead of rethrowing
      return [];
    }
  }

  /// Mark a notification as read
  Future<void> markAsRead(String notificationId) async {
    try {
      await supabase
          .from('notifications')
          .update({'is_read': true})
          .eq('id', notificationId);
      
      logger.i('Notification marked as read: $notificationId');
      await _refreshUnreadCount();
    } catch (e) {
      logger.e('Error marking notification as read: $e');
      rethrow;
    }
  }

  /// Mark all notifications as read for the current user
  Future<void> markAllAsRead() async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      logger.w('Cannot mark all as read: No user logged in');
      return;
    }

    try {
      await supabase
          .from('notifications')
          .update({'is_read': true})
          .eq('user_id', user.id)
          .eq('is_read', false);
      
      logger.i('All notifications marked as read for user: ${user.id}');
      _unreadCountController.add(0); // Update unread count to zero
    } catch (e) {
      logger.e('Error marking all notifications as read: $e');
      rethrow;
    }
  }

  /// Delete a notification
  Future<void> deleteNotification(String notificationId) async {
    try {
      await supabase
          .from('notifications')
          .delete()
          .eq('id', notificationId);
      
      logger.i('Notification deleted: $notificationId');
      await _refreshUnreadCount();
    } catch (e) {
      logger.e('Error deleting notification: $e');
      rethrow;
    }
  }

  /// Create a notification for a specific user
  Future<void> createNotification({
    required String targetUserId,
    required String title,
    required String message,
    String? createdBy,
  }) async {
    try {
      logger.i('Attempting to create notification for user: $targetUserId');
      
      // Get current user ID for created_by if not provided
      final currentUser = supabase.auth.currentUser;
      final creatorId = createdBy ?? currentUser?.id;
      
      // Print the full payload for debugging
      final payload = {
        'user_id': targetUserId,
        'title': title,
        'message': message,
        'is_read': false,
        if (creatorId != null) 'created_by': creatorId,
      };
      logger.i('Notification payload: $payload');
      
      await supabase.from('notifications').insert(payload);
      
      logger.i('Notification created successfully for user: $targetUserId');
    } catch (e) {
      logger.e('Error creating notification: $e');
      rethrow;
    }
  }

  /// Create a notification for a group of users
  Future<void> createGroupNotification({
    required String userGroup,
    required String title,
    required String message,
    String? createdBy,
  }) async {
    try {
      logger.i('Creating group notification for: $userGroup');
      
      // Get current user ID for created_by if not provided
      final currentUser = supabase.auth.currentUser;
      final creatorId = createdBy ?? currentUser?.id;
      
      List<Map<String, dynamic>> users = [];
      
      // Convert userGroup to lowercase for case-insensitive comparison
      final normalizedGroup = userGroup.toLowerCase();
      
      if (normalizedGroup == 'all') {
        users = await _getAllUsersFromProfiles();
      } else {
        users = await _getUsersByRoleFromProfiles(userGroup);
      }
      
      // Log how many users will receive the notification
      logger.i('Sending notification to ${users.length} users');
      
      if (users.isEmpty) {
        logger.w('No users found for group: $userGroup');
        throw Exception('No users found for the selected group');
      }

      // Create notifications for each user with error tracking
      int successCount = 0;
      List<String> failedIds = [];
      
      for (final user in users) {
        try {
          final userId = user['user_id']?.toString();
          if (userId != null && userId.isNotEmpty) {
            await createNotification(
              targetUserId: userId,
              title: title,
              message: message,
              createdBy: creatorId,
            );
            successCount++;
          }
        } catch (e) {
          failedIds.add(user['user_id']?.toString() ?? 'unknown');
          logger.e('Failed to send to user: ${user['user_id']} - $e');
        }
      }
      
      logger.i('Group notification results: $successCount successful, ${failedIds.length} failed');
      
      if (successCount == 0 && failedIds.isNotEmpty) {
        throw Exception('Failed to send any notifications to the selected group');
      }
    } catch (e) {
      logger.e('Error creating group notification: $e');
      rethrow;
    }
  }

  Future<void> refreshNotifications({Function(List<Map<String, dynamic>>)? onRefreshComplete}) async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      logger.w('Cannot refresh notifications: No user logged in');
      onRefreshComplete?.call([]);
      return;
    }

    try {
      // Re-fetch notifications from the database
      final notifications = await getNotifications();
      logger.i('Notifications refreshed successfully');
      
      // Call the callback if provided
      onRefreshComplete?.call(notifications);
    } catch (e) {
      logger.e('Error refreshing notifications: $e');
      onRefreshComplete?.call([]);
    }
  }

  /// Get all users from profiles table
  Future<List<Map<String, dynamic>>> _getAllUsersFromProfiles() async {
    try {
      logger.i('Getting all users from profiles table');
      
      // Query the profiles table directly with proper error handling
      final response = await supabase
          .from('profiles')
          .select('user_id')
          .not('user_id', 'is', null);
      
      logger.i('Successfully retrieved ${response.length} users from profiles');
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      logger.e('Error getting all users from profiles: $e');
      // Return just the current user as fallback
      final currentUser = supabase.auth.currentUser;
      if (currentUser == null) {
        return [];
      }
      return [{'user_id': currentUser.id}];
    }
  }

  /// Get users by role from profiles table
  Future<List<Map<String, dynamic>>> _getUsersByRoleFromProfiles(String role) async {
    try {
      logger.i('Getting users with role: $role');
      
      // Case-insensitive role comparison
      final response = await supabase
          .from('profiles')
          .select('user_id')
          .ilike('role', role);
      
      logger.i('Successfully retrieved ${response.length} users with role $role');
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      logger.e('Error getting users by role from profiles: $e');
      // Return just the current user as fallback
      final currentUser = supabase.auth.currentUser;
      if (currentUser == null) {
        return [];
      }
      return [{'user_id': currentUser.id}];
    }
  }

  void subscribeToNotifications(Function(Map<String, dynamic>) onNewNotification) {
    final user = supabase.auth.currentUser;
    if (user == null) {
      logger.w('Cannot subscribe to notifications: No user logged in');
      return;
    }

    try {
      // Unsubscribe from any existing channel first
      if (_notificationsChannel != null) {
        unsubscribe();
      }

      _notificationsChannel = supabase
        .channel('notifications_${user.id}')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: user.id,
          ),
          callback: (payload) {
            try {
              logger.i('New notification event received');
              final notification = payload.newRecord;
              logger.i('Notification details: ${notification.toString()}');
              onNewNotification(notification);
              _refreshUnreadCount();
            } catch (e) {
              logger.e('Error processing notification payload: $e');
            }
          },
        )
        .subscribe((status, error) {
          if (error != null) {
            logger.e('Subscription error: ${error.toString()}');
          } else {
            logger.i('Successfully subscribed to notifications channel');
          }
        });
    } catch (e) {
      logger.e('Error subscribing to notifications: $e', stackTrace: StackTrace.current);
    }
  }

  /// Unsubscribe from real-time notifications
  void unsubscribe() {
    if (_notificationsChannel != null) {
      try {
        supabase.removeChannel(_notificationsChannel!);
        logger.i('Unsubscribed from notifications');
      } catch (e) {
        logger.e('Error unsubscribing from notifications: $e');
      }
      _notificationsChannel = null;
    }
  }

  /// Get unread notifications count as a stream
  Stream<int> getUnreadNotificationsCount() {
    // Initialize the unread count
    _refreshUnreadCount();
    
    // Return the stream
    return _unreadCountController.stream;
  }

  /// Refresh the unread count
  Future<void> _refreshUnreadCount() async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      _unreadCountController.add(0);
      return;
    }

    try {
      final response = await supabase
          .from('notifications')
          .select('user_id')
          .eq('user_id', user.id)
          .eq('is_read', false);
      
      // Count is simply the length of the response array
      final int count = response.length;
      logger.i('Unread notifications count: $count');
      _unreadCountController.add(count);
    } catch (e) {
      logger.e('Error getting unread count: $e');
      // Don't update the count if there's an error
    }
  }

  /// Update unread count from a list of notifications
  void _updateUnreadCountFromNotifications(List<Map<String, dynamic>> notifications) {
    final int count = notifications.where((n) => n['is_read'] == false).length;
    logger.i('Updating unread count from notifications list: $count');
    _unreadCountController.add(count);
  }
  
  /// Clean up resources when the service is no longer needed
  void dispose() {
    unsubscribe();
    if (!_unreadCountController.isClosed) {
      _unreadCountController.close();
    }
  }
}