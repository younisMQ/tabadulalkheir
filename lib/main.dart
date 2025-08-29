import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:sizer/sizer.dart';

import 'services/notification_service.dart';
import 'services/firebase_service.dart';

import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/auth/verify_email_screen.dart';
import 'screens/auth/reset_password_screen.dart';
import 'screens/shell/app_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // تهيئة الإشعارات (FCM + Local notifications)
  await NotificationService.instance.init();

  runApp(const TabadulApp());
}

class TabadulApp extends StatelessWidget {
  const TabadulApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Sizer(
      builder: (context, orientation, deviceType) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'تبادل الخير',
          theme: ThemeData(
            fontFamily: 'Almarai',
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF5B9F91),
            ),
            useMaterial3: true,
          ),
          // التوجيه
          initialRoute: FirebaseService.isLoggedIn ? '/shell' : '/login',
          routes: {
            '/login': (_) => const LoginScreen(),
            '/register': (_) => const RegisterScreen(),
            '/verify-email': (_) => const VerifyEmailScreen(),
            '/reset-password': (_) => const ResetPasswordScreen(),
            '/shell': (_) => const AppShell(),
          },
        );
      },
    );
  }
}
