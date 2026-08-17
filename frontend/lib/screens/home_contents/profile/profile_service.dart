import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileService {
  final SupabaseClient _supabase;

  ProfileService(this._supabase);

  String getRoleTableName(String role) {
    switch (role.toLowerCase()) {
      case 'student': return 'student';
      case 'staff': return 'staff';
      case 'faculty': return 'faculty';
      case 'parent': return 'parent';
      default: throw Exception('Unknown role: $role');
    }
  }

  Future<Map<String, dynamic>> getFullProfile() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('Not authenticated');

      final profileResponse = await _supabase
          .from('profiles')
          .select()
          .eq('user_id', userId)
          .single();

      final role = profileResponse['role'] as String;
      final roleTable = getRoleTableName(role);
      debugPrint('Accessing role table: $roleTable');

      Map<String, dynamic> roleData = {};
      try {
        final roleResponse = await _supabase
            .from(roleTable)
            .select()
            .eq('user_id', userId)
            .maybeSingle();
        roleData = roleResponse ?? {};
      } on PostgrestException catch (e) {
        if (e.code != '42P01') rethrow;
        debugPrint('Role table $roleTable not found');
      }

      return {...profileResponse, 'role_data': roleData};
    } catch (e) {
      debugPrint('Error fetching profile: $e');
      rethrow;
    }
  }

  Future<void> updateProfile({
    String? displayName,
    String? avatarUrl,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('Not authenticated');

      final updateData = {
        'updated_at': DateTime.now().toIso8601String(),
      };

      if (displayName != null && displayName.isNotEmpty) {
        updateData['display_name'] = displayName;
      }
      if (avatarUrl != null && avatarUrl.isNotEmpty) {
        updateData['avatar_url'] = avatarUrl;
      }

      await _supabase.from('profiles').update(updateData).eq('user_id', userId);
    } catch (e) {
      debugPrint('Error updating profile: $e');
      rethrow;
    }
  }

  Future<String?> uploadAvatar(Uint8List imageBytes) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return null;

      // Delete old avatar if exists
      final oldUrl = await _supabase
          .from('profiles')
          .select('avatar_url')
          .eq('user_id', userId)
          .single()
          .then((res) => res['avatar_url'] as String?)
          .catchError((_) => null);

      if (oldUrl != null) {
        try {
          final oldPath = oldUrl.split('/avatars/').last;
          await _supabase.storage.from('profile-images').remove(['avatars/$oldPath']);
        } catch (e) {
          debugPrint('Error deleting old avatar: $e');
        }
      }

      // Upload new avatar
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final filePath = 'avatars/$userId/${timestamp}_avatar.jpg';
      debugPrint('Attempting avatar upload to: $filePath');

      await _supabase.storage
          .from('profile-images')
          .uploadBinary(
            filePath, 
            imageBytes,
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              upsert: true,
            ),
          );

      final publicUrl = _supabase.storage
          .from('profile-images')
          .getPublicUrl(filePath);

      debugPrint('Avatar upload successful. URL: $publicUrl');
      return publicUrl;
    } catch (e, stackTrace) {
      debugPrint('Avatar upload error: $e');
      debugPrint('Stack trace: $stackTrace');
      return null;
    }
  }

  Future<void> updateRoleSpecificData(Map<String, dynamic> data) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('Not authenticated');

      final role = (await _supabase
          .from('profiles')
          .select('role')
          .eq('user_id', userId)
          .single())['role'] as String;

      final roleTable = getRoleTableName(role);
      debugPrint('Updating $roleTable with data: $data');

      final cleanData = data.map((key, value) => MapEntry(key, value?.toString()));

      final updateData = {
        'user_id': userId,
        'updated_at': DateTime.now().toIso8601String(),
        ...cleanData,
      }..removeWhere((k, v) => v == null);

      debugPrint('Final update payload: $updateData');
      
      await _supabase.from(roleTable).upsert(
        updateData,
        onConflict: 'user_id',
      );

      debugPrint('Role-specific update successful');
    } catch (e) {
      debugPrint('Role update error: $e');
      rethrow;
    }
  }
}