import 'package:flutter/material.dart';
import './signup.dart';
import 'dart:ui';
import 'package:flutter_animate/flutter_animate.dart';
import 'home_contents/home_page.dart';
import 'package:provider/provider.dart';
import '../screens/home_contents/quick access/notification_model.dart'; // Adjust the path as needed
import '../services/auth_service.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  LoginPageState createState() => LoginPageState();
}

class LoginPageState extends State<LoginPage> with SingleTickerProviderStateMixin {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  bool isLoading = false;
  bool isPasswordVisible = false;
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  // Enhanced animated login form with subtle, non-interfering animations
  Widget _buildAnimatedLoginForm(bool isSmallScreen) {
    return Container(
      width: isSmallScreen ? double.infinity : 380,
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome text with subtle animations
          const Text(
            "Welcome!",
            style: TextStyle(
              fontSize: 24, 
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          )
          .animate()
          .fadeIn(duration: 800.ms, curve: Curves.easeOutQuad)
          .slideX(begin: -0.1, end: 0, duration: 800.ms, curve: Curves.easeOutQuad),
          
          const SizedBox(height: 8),
          
          // Subtitle with staggered animation
          const Text(
            "Log in to continue to your account",
            style: TextStyle(
              fontSize: 14,
              color: Colors.black54,
            ),
          )
          .animate()
          .fadeIn(delay: 200.ms, duration: 800.ms, curve: Curves.easeOutQuad)
          .slideX(begin: -0.1, end: 0, delay: 200.ms, duration: 800.ms, curve: Curves.easeOutQuad),
          
          const SizedBox(height: 30),
          
          // Form fields with staggered animations
          TextField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
              labelText: 'Email Address',
              hintText: 'Enter your email',
              prefixIcon: const Icon(Icons.email_outlined),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: Colors.grey.shade400,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: Colors.grey.shade400,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Colors.blue,
                  width: 2,
                ),
              ),
              filled: true,
              fillColor: Colors.grey.shade50,
              contentPadding: const EdgeInsets.symmetric(
                vertical: 16,
                horizontal: 16,
              ),
            ),
          )
          .animate()
          .fadeIn(delay: 300.ms, duration: 800.ms)
          .scale(begin: const Offset(0.95, 0.95), end: const Offset(1, 1), delay: 300.ms, duration: 800.ms, curve: Curves.easeOutQuint),
          
          const SizedBox(height: 20),
          
          // Password field with staggered animation
          TextField(
            controller: passwordController,
            obscureText: !isPasswordVisible,
            decoration: InputDecoration(
              labelText: 'Password',
              hintText: 'Enter your password',
              prefixIcon: const Icon(Icons.lock_outline),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: Colors.grey.shade400,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: Colors.grey.shade400,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Colors.blue,
                  width: 2,
                ),
              ),
              filled: true,
              fillColor: Colors.grey.shade50,
              contentPadding: const EdgeInsets.symmetric(
                vertical: 16,
                horizontal: 16,
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  isPasswordVisible 
                      ? Icons.visibility_rounded 
                      : Icons.visibility_off_rounded,
                  color: Colors.grey.shade600,
                ),
                onPressed: () {
                  setState(() {
                    isPasswordVisible = !isPasswordVisible;
                  });
                },
              ),
            ),
          )
          .animate()
          .fadeIn(delay: 400.ms, duration: 800.ms)
          .scale(begin: const Offset(0.95, 0.95), end: const Offset(1, 1), delay: 400.ms, duration: 800.ms, curve: Curves.easeOutQuint),
          
          const SizedBox(height: 30),
          
          // Login button with animated highlight
          ElevatedButton(
            onPressed: loginUser,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 54),
              backgroundColor: Colors.blue.shade700,
              foregroundColor: Colors.white,
              elevation: 4,
              shadowColor: Colors.black.withOpacity(0.3),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              "Log In",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          )
          .animate()
          .fadeIn(delay: 500.ms, duration: 800.ms)
          //.shimmer(delay: 1200.ms, duration: 1200.ms, color: Colors.white.withOpacity(0.1), curve: Curves.easeIn)
          .elevation(begin: 0, end: 8, delay: 500.ms, duration: 1200.ms, curve: Curves.easeOutQuint),

          const SizedBox(height: 15),

          // Sign up text button with animation
          TextButton(
          onPressed: () {
             Navigator.push(
                context,
                   MaterialPageRoute(builder: (context) => const SignupPage()),
             );
          },
          child: const Text(
              "Don't have an account? Sign Up",
              style: TextStyle(
                fontSize: 14,
                color: Colors.blue,
                fontWeight: FontWeight.w500,
              ),
          ),
        )
        .animate()
        .fadeIn(delay: 600.ms, duration: 800.ms)
        ],
      ),
    )
    .animate()
    .fadeIn(duration: 800.ms, curve: Curves.easeOutQuad)
    .slideY(begin: 0.05, end: 0, duration: 800.ms, curve: Curves.easeOutQuint);
  }

  Future<void> loginUser() async {
  if (emailController.text.isEmpty || passwordController.text.isEmpty) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Please enter email and password.'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.redAccent,
      ),
    );
    return;
  }

  setState(() {
    isLoading = true;
  });

  try {
    // Use the AuthService instead of direct http call
    final data = await AuthService.loginUser(
      emailController.text.trim(),
      passwordController.text,
    );

    if (!mounted) return;

    if (data != null) {
      // Refresh the notification provider after login
      try {
        final notificationProvider = Provider.of<NotificationProvider>(context, listen: false);
        await notificationProvider.refreshAfterLogin();
      } catch (e) {
        print('Error refreshing notifications: $e');
        // Continue with navigation even if this fails
      }

      // Successfully logged in
      final String role = data['role'];
      //final String userId = data['user_id']; // Store user_id if needed
      //final String token = data['access_token']; // Store token for authenticated requests

      // Navigate to the home page with the role
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => HomePage(role: role)),
      );
    } else {
      // Handle login failure
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Login failed. Please check your credentials.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Network error: $e'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.redAccent,
      ),
    );
  } finally {
    if (mounted) {
      setState(() {
        isLoading = false;
      });
    }
  }
}
  @override
  Widget build(BuildContext context) {
    final Size screenSize = MediaQuery.of(context).size;
    final bool isSmallScreen = screenSize.width < 600;
    
    return Scaffold(
      body: Stack(
        children: [
          // Background image with gradient overlay
          Positioned.fill(
            child: ShaderMask(
              shaderCallback: (Rect bounds) {
                return LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black.withOpacity(0.7)],
                  stops: const [0.4, 1.0],
                ).createShader(bounds);
              },
              blendMode: BlendMode.darken,
              child: Image.asset(
                'assets/background.jpg',
                fit: BoxFit.cover,
              ),
            ),
          ),
          
          // Frosted glass effect
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
              child: Container(
                color: Colors.black.withOpacity(0.1),
                height: double.infinity,
                width: double.infinity,
              ),
            ),
          ),
          
          // Loading overlay
          if (isLoading)
            Positioned.fill(
              child: Container(
                color: Colors.black.withOpacity(0.7),
                child: Center(
                  child: ScaleTransition(
                    scale: _scaleAnimation,
                    child: Container(
                      padding: const EdgeInsets.all(30),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white30, width: 1),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.3),
                            blurRadius: 15,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Hero(
                            tag: 'app_logo',
                            child: Image.asset(
                              'assets/favicon.png',
                              width: 100,
                              height: 100,
                            ),
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            "Officified",
                            style: TextStyle(
                              color: Colors.white, 
                              fontSize: 26, 
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                "Logging in...",
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.9), 
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            
          // Login form
          if (!isLoading)
            Positioned.fill(
              child: SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Logo with entrance animation
                        Hero(
                          tag: 'app_logo',
                          child: Image.asset(
                            'assets/favicon.png',
                            width: 120,
                            height: 120,
                          ),
                        )
                        .animate()
                        .fadeIn(duration: 800.ms)
                        .scale(
                          begin: const Offset(0.8, 0.8),
                          end: const Offset(1, 1),
                          duration: 1000.ms,
                          curve: Curves.elasticOut
                        ),
                        
                        const SizedBox(height: 15),
                        
                        // App title with animation
                        const Text(
                          "Officified",
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 1.5,
                            shadows: [
                              Shadow(
                                color: Colors.black54,
                                offset: Offset(0, 2),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                        )
                        .animate()
                        .fadeIn(delay: 100.ms, duration: 800.ms)
                        .slideY(begin: 0.2, end: 0, delay: 100.ms, duration: 600.ms, curve: Curves.easeOutQuint),
                        
                        const SizedBox(height: 5),
                        
                        // Subtitle with animation
                        Text(
                          "Digitalized Campus Office Services",
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.white.withOpacity(0.8),
                            fontWeight: FontWeight.w400,
                          ),
                        )
                        .animate()
                        .fadeIn(delay: 200.ms, duration: 800.ms)
                        .slideY(begin: 0.2, end: 0, delay: 200.ms, duration: 600.ms, curve: Curves.easeOutQuint),
                        
                        const SizedBox(height: 40),
                        
                        // Enhanced animated login form
                        _buildAnimatedLoginForm(isSmallScreen),
                        
                        const SizedBox(height: 30),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}