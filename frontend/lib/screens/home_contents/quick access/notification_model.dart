import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'notification_service.dart';
import '../../../main.dart' show supabase;

/// Model class for notifications
class NotificationModel {
  final String id;
  final String userId;
  final String title;
  final String message;
  final DateTime createdAt;
  bool isRead;

  NotificationModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.message,
    required this.createdAt,
    this.isRead = false,
  });

  factory NotificationModel.fromMap(Map<String, dynamic> map) {
    return NotificationModel(
      id: map['id'],
      userId: map['user_id'],
      title: map['title'] ?? 'Notification',
      message: map['message'] ?? '',
      createdAt: DateTime.parse(map['created_at']),
      isRead: map['is_read'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'message': message,
      'created_at': createdAt.toIso8601String(),
      'is_read': isRead,
    };
  }
}

/// Provider for managing notification state throughout the app
class NotificationProvider extends ChangeNotifier {
  final logger = Logger();
  final NotificationService _notificationService = NotificationService();
  
  List<NotificationModel> _notifications = [];
  bool _isLoading = true;
  int _unreadCount = 0;
  bool _isStaff = false;

  List<NotificationModel> get notifications => _notifications;
  bool get isLoading => _isLoading;
  int get unreadCount => _unreadCount;
  bool get isStaff => _isStaff;

  NotificationProvider() {
    // Check if user is authenticated before initializing
    final currentUser = supabase.auth.currentUser;
    if (currentUser != null) {
      _initialize();
    } else {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Method to call after login
  Future<void> refreshAfterLogin() async {
    _isLoading = true;
    notifyListeners();
    await _initialize();
    debugState(); // Log the state after login
  }
  
  // Method to call after logout
  void clearAfterLogout() {
    _notifications = [];
    _unreadCount = 0;
    _isStaff = false;
    _isLoading = false;
    _notificationService.unsubscribe();
    notifyListeners();
  }

  Future<void> _initialize() async {
    await _checkUserRole();
    await loadNotifications();
    _subscribeToNotifications();
  }

  Future<void> _checkUserRole() async {
    try {
      _isStaff = await _notificationService.checkIfUserIsStaff();
      logger.i('User is staff: $_isStaff');
      notifyListeners();
    } catch (e) {
      logger.e('Error checking user role: $e');
      _isStaff = false;
      notifyListeners();
    }
  }

  Future<void> loadNotifications() async {
    try {
      _isLoading = true;
      notifyListeners();

      final user = supabase.auth.currentUser;
      logger.i('Loading notifications for user ID: ${user?.id}');

      final notificationsList = await _notificationService.getNotifications();
      logger.i('Received ${notificationsList.length} notifications from service');
      
      _notifications = notificationsList
          .map((map) => NotificationModel.fromMap(map))
          .toList();
      
      _updateUnreadCount();
      
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      logger.e('Error loading notifications: $e');
      _isLoading = false;
      notifyListeners();
    }
  }

  void _subscribeToNotifications() {
    logger.i('Setting up notification subscription');
    _notificationService.subscribeToNotifications((notification) {
      logger.i('Received real-time notification: ${notification['id']}');
      final newNotification = NotificationModel.fromMap(notification);
      
      _notifications.insert(0, newNotification);
      _updateUnreadCount();
      
      notifyListeners();
    });
  }

  Future<void> markAsRead(String notificationId) async {
    await _notificationService.markAsRead(notificationId);
    
    final index = _notifications.indexWhere((n) => n.id == notificationId);
    if (index != -1) {
      _notifications[index].isRead = true;
      _updateUnreadCount();
      notifyListeners();
    }
  }

  Future<void> markAllAsRead() async {
    await _notificationService.markAllAsRead();
    
    for (var notification in _notifications) {
      notification.isRead = true;
    }
    
    _updateUnreadCount();
    notifyListeners();
  }

  Future<void> deleteNotification(String notificationId) async {
    await _notificationService.deleteNotification(notificationId);
    
    _notifications.removeWhere((n) => n.id == notificationId);
    _updateUnreadCount();
    
    notifyListeners();
  }

  Future<void> sendNotification({
    String? targetUserId,
    String? userGroup,
    required String title,
    required String message,
  }) async {
    try {
      if (targetUserId != null && targetUserId.isNotEmpty) {
        await _notificationService.createNotification(
          targetUserId: targetUserId,
          title: title,
          message: message,
        );
      } else if (userGroup != null) {
        await _notificationService.createGroupNotification(
          userGroup: userGroup,
          title: title,
          message: message,
        );
      }
    } catch (e) {
      logger.e('Error sending notification: $e');
      rethrow;
    }
  }

  Future<void> refreshNotifications() async {
    _isLoading = true;
    notifyListeners();
    
    await _notificationService.refreshNotifications(
      onRefreshComplete: (notificationsList) {
        _notifications = notificationsList
            .map((map) => NotificationModel.fromMap(map))
            .toList();
        
        _updateUnreadCount();
        _isLoading = false;
        notifyListeners();
      }
    );
  }

  void _updateUnreadCount() {
    _unreadCount = _notifications.where((n) => !n.isRead).length;
    logger.i('Updated unread count: $_unreadCount');
  }

  // Method to log the current state for debugging
  void debugState() {
    logger.i('Notification Provider state:');
    logger.i('Is loading: $_isLoading');
    logger.i('Is staff: $_isStaff');
    logger.i('Notification count: ${_notifications.length}');
    logger.i('Unread count: $_unreadCount');
    logger.i('Current user: ${supabase.auth.currentUser?.id}');
  }

  @override
  void dispose() {
    _notificationService.unsubscribe();
    super.dispose();
  }
}