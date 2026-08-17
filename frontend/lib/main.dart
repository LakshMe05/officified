import 'package:provider/provider.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/login_page.dart';
import 'screens/home_contents/quick access/notification_model.dart';
import 'screens/documents/portant_service.dart';
import 'screens/documents/template_service.dart';
import 'screens/home_contents/profile/profile_service.dart'; // Add this import
import 'config.dart';

final supabase = Supabase.instance.client;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    anonKey: AppConfig.supabaseAnonKey,
    debug: true, 
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
        Provider<PortantService>(
          create: (_) => PortantService(
            supabaseClient: Supabase.instance.client,
            portantApiKey: AppConfig.portantApiKey,
          ),
        ),
        Provider<TemplateService>(
          create: (_) => TemplateService(supabaseClient: supabase),
        ),
        Provider<String>(
          create: (_) => supabase.auth.currentUser?.id ?? '',
        ),
        // Add ProfileService provider
        Provider<ProfileService>(
          create: (_) => ProfileService(supabase),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        initialRoute: '/login',
        routes: {
          '/login': (context) => const LoginPage(),  
        },
      ),
    );
  }
}