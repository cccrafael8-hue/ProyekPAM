import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../shared/widgets/admin_shell.dart';
import 'app_user.dart';
import 'auth_service.dart';
import 'email_verification_page.dart';
import 'home_page.dart';
import 'login_page.dart';

/// Splash F01: memeriksa sesi lokal, lalu mengarahkan pengguna ke beranda
/// sesuai role (Admin/Pelanggan) atau ke halaman login bila belum masuk.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    _next();
  }

  Future<void> _next() async {
    // Beri waktu logo tampil sebentar sambil sesi diperiksa.
    final results = await Future.wait<Object?>([
      Future<void>.delayed(const Duration(milliseconds: 1400)),
      AuthService().restoreSession().catchError((_) => null),
    ]);
    if (!mounted) return;

    final user = results[1] as AppUser?;
    final firebaseUser =
        Firebase.apps.isNotEmpty ? FirebaseAuth.instance.currentUser : null;
    final firebaseLoggedIn = firebaseUser != null;

    final Widget tujuan;
    if (user != null && firebaseLoggedIn) {
      if (!firebaseUser.emailVerified) {
        tujuan = EmailVerificationPage(email: firebaseUser.email ?? user.email);
      } else {
        tujuan = user.isAdmin ? const AdminShell() : const HomePage();
      }
    } else {
      // Sesi API ada tapi Firebase sudah keluar (atau sebaliknya):
      // anggap belum login agar token tidak dipakai setengah-setengah.
      if (user != null) await AuthService().logout();
      if (!mounted) return;
      tujuan = const LoginPage();
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => tujuan),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primarySoft,
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 900),
          builder: (_, value, child) => Opacity(opacity: value, child: child),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 104,
                height: 104,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.storefront_rounded,
                  size: 52,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'NusaMart',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Belanja Harian Tenang & Terpercaya',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 56),
              const SizedBox(
                width: 120,
                child: LinearProgressIndicator(
                  color: AppColors.primary,
                  backgroundColor: AppColors.border,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Memeriksa sesi lokal...',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
