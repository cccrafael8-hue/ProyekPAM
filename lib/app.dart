import 'package:flutter/material.dart';

import 'core/constants/app_colors.dart';
import 'shared/widgets/admin_shell.dart';

class NusaMartApp extends StatelessWidget {
  const NusaMartApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NusaMart',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          primary: AppColors.primary,
          surface: AppColors.surface,
        ),
        fontFamily: 'Roboto',
      ),
      home: const AdminShell(initialIndex: 1),
    );
  }
}

