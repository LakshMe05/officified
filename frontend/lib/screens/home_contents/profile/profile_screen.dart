import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'profile_viewmodel.dart';
import '../profile/profile_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> 
    with TickerProviderStateMixin {
  late AnimationController _avatarAnimationController;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final ScrollController _scrollController = ScrollController();
  double _avatarSize = 120.0;

  @override
  void initState() {
    super.initState();
    _avatarAnimationController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(_fadeController);
    _scrollController.addListener(() {
      setState(() {
        _avatarSize = 120.0 - (_scrollController.offset / 5).clamp(0.0, 40.0);
      });
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fadeController.forward();
    });
  }

  @override
  void dispose() {
    _avatarAnimationController.dispose();
    _fadeController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.blue.shade50,
              Colors.white,
            ],
          ),
        ),
        child: ChangeNotifierProvider(
          create: (context) => ProfileViewModel(
            context.read<ProfileService>(),
          )..loadProfile(),
          child: Consumer<ProfileViewModel>(
            builder: (context, viewModel, _) {
              if (viewModel.isLoading && viewModel.profileData == null) {
                return const Center(child: CircularProgressIndicator());
              }

              final profile = viewModel.profileData;
              if (profile == null) {
                return const Center(child: Text('Failed to load profile'));
              }

              final roleData = (profile['role_data'] ?? {}) as Map<String, dynamic>;
              final role = (profile['role'] as String).toLowerCase();
              
              return FadeTransition(
                opacity: _fadeAnimation,
                child: RefreshIndicator(
                  onRefresh: () async {
                    await viewModel.loadProfile();
                  },
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          _buildAvatarSection(context, viewModel),
                          const SizedBox(height: 24),
                          _buildProfileForm(context, viewModel, profile, roleData, role),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarSection(BuildContext context, ProfileViewModel viewModel) {
    return Center(
      child: GestureDetector(
        onTap: () async {
          await viewModel.pickImage();
          _avatarAnimationController
            ..reset()
            ..forward();
        },
        child: ScaleTransition(
          scale: CurvedAnimation(
            parent: _avatarAnimationController,
            curve: Curves.fastOutSlowIn,
          ),
          child: Column(
            children: [
              Container(
                width: _avatarSize,
                height: _avatarSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Colors.blue.shade400, Colors.blue.shade700],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blue.shade200.withOpacity(0.5),
                      blurRadius: 10,
                      spreadRadius: 2,
                      offset: const Offset(0, 5),
                    )
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: _avatarSize - 10,
                      height: _avatarSize - 10,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                      ),
                      child: ClipOval(
                        child: Image(
                          image: viewModel.getImageProvider(),
                          fit: BoxFit.cover,
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return Center(
                              child: CircularProgressIndicator(
                                value: loadingProgress.expectedTotalBytes != null
                                    ? loadingProgress.cumulativeBytesLoaded /
                                        loadingProgress.expectedTotalBytes!
                                    : null,
                              ),
                            );
                          },
                          errorBuilder: (context, error, stackTrace) {
                            return Icon(
                              Icons.person,
                              size: _avatarSize * 0.4,
                              color: Colors.blueGrey.shade300,
                            );
                          },
                        ),
                      ),
                    ),
                    if (viewModel.isUploadingImage)
                      const CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                      ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.blue.shade700,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 6,
                              spreadRadius: 1,
                            )
                          ],
                        ),
                        child: const Icon(
                          Icons.camera_alt,
                          size: 18,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                viewModel.profileData?['display_name'] ?? 'No Name',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.blue.shade900,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                viewModel.profileData?['email'] ?? '',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey.shade600,
                    ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _getRoleColor(viewModel.profileData?['role'] ?? ''),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  (viewModel.profileData?['role'] as String? ?? '').toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileForm(
    BuildContext context,
    ProfileViewModel viewModel,
    Map<String, dynamic> profile,
    Map<String, dynamic> roleData,
    String role,
  ) {
    final displayNameController = TextEditingController(
      text: profile['display_name'] as String? ?? '',
    );
    
    final roleSpecificController = TextEditingController(
      text: _getRoleSpecificValue(role, roleData),
    );

    final addressController = TextEditingController(
      text: roleData['address'] as String? ?? '',
    );
    final departmentController = TextEditingController(
      text: _getDepartmentValue(role, roleData),
    );

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Profile Information',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.blue.shade800,
                  ),
            ),
            const SizedBox(height: 16),
            _buildAnimatedFormField(
              context: context,
              controller: displayNameController,
              label: 'Display Name',
              icon: Icons.person_outline,
              isRequired: true,
            ),
            const SizedBox(height: 16),
            
            if (role == 'student') 
              _buildAnimatedFormField(
                context: context,
                controller: roleSpecificController,
                label: 'Class',
                icon: Icons.school_outlined,
                isRequired: true,
              ),
            
            if (role == 'staff' || role == 'faculty') ...[
              _buildAnimatedFormField(
                context: context,
                controller: roleSpecificController,
                label: 'Position',
                icon: Icons.work_outlined,
                isRequired: true,
              ),
              const SizedBox(height: 16),
              _buildAnimatedFormField(
                context: context,
                controller: addressController,
                label: 'Address',
                icon: Icons.location_on_outlined,
              ),
              const SizedBox(height: 16),
              _buildAnimatedFormField(
                context: context,
                controller: departmentController,
                label: 'Department',
                icon: Icons.business_outlined,
              ),
            ],
            
            if (role == 'parent')
              _buildAnimatedFormField(
                context: context,
                controller: roleSpecificController,
                label: 'Phone Number',
                icon: Icons.phone_outlined,
                isRequired: true,
                keyboardType: TextInputType.phone,
              ),
            
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade700,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                  shadowColor: Colors.blue.shade200,
                ),
                onPressed: viewModel.isLoading
                    ? null
                    : () async {
                        if (_formKey.currentState!.validate()) {
                          await _saveProfile(
                            context,
                            viewModel, 
                            displayNameController.text,
                            roleSpecificController.text,
                            addressController.text,
                            departmentController.text,
                          );
                        }
                      },
                child: viewModel.isLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'SAVE CHANGES',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnimatedFormField({
    required BuildContext context,
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isRequired = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Colors.blue.shade600),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.blue.shade600, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        labelStyle: TextStyle(color: Colors.grey.shade600),
      ),
      style: TextStyle(color: Colors.grey.shade800),
      validator: isRequired
          ? (value) {
              if (value == null || value.isEmpty) {
                return 'This field is required';
              }
              return null;
            }
          : null,
    );
  }

  String _getRoleSpecificValue(String role, Map<String, dynamic> roleData) {
    switch (role) {
      case 'student':
        return roleData['sclass']?.toString() ?? '';
      case 'staff':
      case 'faculty':
        return roleData['position']?.toString() ?? '';
      case 'parent':
        return roleData['phone']?.toString() ?? '';
      default:
        return '';
    }
  }

  String _getDepartmentValue(String role, Map<String, dynamic> roleData) {
    switch (role) {
      case 'student':
        return roleData['sdept']?.toString() ?? '';
      case 'staff':
        return roleData['department']?.toString() ?? '';
      case 'faculty':
        return roleData['fdept']?.toString() ?? '';
      default:
        return '';
    }
  }

  Color _getRoleColor(String role) {
    switch (role.toLowerCase()) {
      case 'student':
        return Colors.green.shade600;
      case 'faculty':
        return Colors.purple.shade600;
      case 'staff':
        return Colors.orange.shade600;
      case 'parent':
        return Colors.blue.shade600;
      default:
        return Colors.grey.shade600;
    }
  }

  Future<void> _saveProfile(
    BuildContext context,
    ProfileViewModel viewModel,
    String displayName,
    String roleSpecificValue,
    String address,
    String department,
  ) async {
    if (_formKey.currentState!.validate()) {
      try {
        await viewModel.updateProfile(
          displayName: displayName.isNotEmpty ? displayName : null,
          roleSpecificValue: roleSpecificValue.isNotEmpty ? roleSpecificValue : null,
          address: address.isNotEmpty ? address : null,
          department: department.isNotEmpty ? department : null,
        );
        
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Profile updated successfully'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${e.toString().replaceAll('Exception: ', '')}'),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }
}