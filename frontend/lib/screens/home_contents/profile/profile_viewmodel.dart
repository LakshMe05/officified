import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'profile_service.dart';

class ProfileViewModel with ChangeNotifier {
  final ProfileService _profileService;
  Map<String, dynamic>? _profileData;
  bool _isLoading = false;
  bool _isUploadingImage = false;
  Uint8List? _selectedImage;

  ProfileViewModel(this._profileService);

  Map<String, dynamic>? get profileData => _profileData;
  bool get isLoading => _isLoading;
  bool get isUploadingImage => _isUploadingImage;
  Uint8List? get selectedImage => _selectedImage;

  Future<void> loadProfile() async {
    _isLoading = true;
    notifyListeners();

    try {
      _profileData = await _profileService.getFullProfile();
      debugPrint('Profile loaded: $_profileData');
    } catch (e, stackTrace) {
      debugPrint('Error loading profile: $e');
      debugPrint('Stack trace: $stackTrace');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> pickImage() async {
    try {
      _isUploadingImage = true;
      notifyListeners();

      final pickedFile = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 800,
      );
      
      if (pickedFile != null) {
        _selectedImage = await pickedFile.readAsBytes();
        notifyListeners();
        
        debugPrint('Starting avatar upload...');
        String? newAvatarUrl = await _profileService.uploadAvatar(_selectedImage!);
        debugPrint('Avatar upload result: ${newAvatarUrl ?? "FAILED"}');

        if (newAvatarUrl != null) {
          await _profileService.updateProfile(avatarUrl: newAvatarUrl);
          await loadProfile();
        }
      }
    } catch (e, stackTrace) {
      debugPrint('Image pick/upload error: $e');
      debugPrint('Stack trace: $stackTrace');
    } finally {
      _isUploadingImage = false;
      notifyListeners();
    }
  }

  ImageProvider getImageProvider() {
    try {
      if (_selectedImage != null) {
        return MemoryImage(_selectedImage!);
      }
      
      final avatarUrl = _profileData?['avatar_url']?.toString();
      if (avatarUrl != null && avatarUrl.isNotEmpty) {
        final uri = Uri.parse(avatarUrl);
        if (uri.isAbsolute) {
          return NetworkImage(avatarUrl);
        }
      }
    } catch (e) {
      debugPrint('Image provider error: $e');
    }
    
    return const AssetImage('profilePic.jpg');
  }

  Future<void> updateProfile({
    String? displayName,
    String? roleSpecificValue,
    String? address,
    String? department,
  }) async {
    if (_profileData == null) return;

    _isLoading = true;
    notifyListeners();

    try {
      debugPrint('''
      Updating profile with:
      Display Name: $displayName
      Role Value: $roleSpecificValue
      Address: $address
      Department: $department
      ''');

      String? newAvatarUrl;
      if (_selectedImage != null) {
        newAvatarUrl = await _profileService.uploadAvatar(_selectedImage!);
        debugPrint('New avatar URL: ${newAvatarUrl ?? "NONE"}');
      }

      await _profileService.updateProfile(
        displayName: displayName,
        avatarUrl: newAvatarUrl,
      );

      final role = (_profileData!['role'] as String).toLowerCase();
      final roleData = <String, dynamic>{};
      
      switch (role) {
        case 'student':
          if (roleSpecificValue != null) roleData['sclass'] = roleSpecificValue;
          if (address != null) roleData['saddress'] = address;
          if (department != null) roleData['sdept'] = department;
          break;
        case 'staff':
          if (roleSpecificValue != null) roleData['position'] = roleSpecificValue;
          if (displayName != null) roleData['staffname'] = displayName;
          if (address != null) roleData['address'] = address;
          if (department != null) roleData['department'] = department;
          break;
        case 'faculty':
          if (roleSpecificValue != null) roleData['position'] = roleSpecificValue;
          if (displayName != null) roleData['fname'] = displayName;
          if (address != null) roleData['faddress'] = address;
          if (department != null) roleData['fdept'] = department;
          break;
        case 'parent':
          if (roleSpecificValue != null) roleData['phone'] = roleSpecificValue;
          if (address != null) roleData['address'] = address;
          break;
      }

      debugPrint('Constructed role data: $roleData');
      
      if (roleData.isNotEmpty) {
        await _profileService.updateRoleSpecificData(roleData);
      }

      await loadProfile();
    } catch (e, stackTrace) {
      debugPrint('Profile update error: $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}