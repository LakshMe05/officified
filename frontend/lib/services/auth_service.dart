// Updated auth_service.dart
//import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:logging/logging.dart';
import '../main.dart' show supabase;

class AuthService {
  static final _logger = Logger('AuthService');
  
  static Future<Map<String, dynamic>?> loginUser(String email, String password) async {
    try {
      // Use Supabase auth instead of custom API
      final response = await supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
      
      if (response.user == null) {
        _logger.warning('Login failed: No user returned');
        return null;
      }
      
      // Get user role from profiles table
      final profileData = await supabase
        .from('profiles')
        .select('role')
        .eq('user_id', response.user!.id)
        .single();
      
      return {
        'user_id': response.user!.id,
        'role': profileData['role'] ?? 'User',
        'access_token': response.session!.accessToken,
      };
    } catch (e) {
      _logger.severe('Error during login request', e);
      return null;
    }
  }
  
  static Future<void> logoutUser() async {
    try {
      await supabase.auth.signOut();
    } catch (e) {
      _logger.severe('Error during logout', e);
    }
  }
}