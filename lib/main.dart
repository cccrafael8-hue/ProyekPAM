import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'core/theme.dart';
import 'features/auth/splash_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Firebase belum disiapkan: $e');
  }
  runApp(MaterialApp(
    title: 'NusaMart',
    debugShowCheckedModeBanner: false,
    theme: appTheme,
    home: const SplashPage(),
  ));
}