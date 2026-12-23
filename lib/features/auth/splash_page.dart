import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import '../../core/theme.dart';
import 'home_page.dart';
import 'login_page.dart';

const cream = Color(0xFFFDF1CF);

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
    await Future.delayed(const Duration(seconds: 3)); // lama splash
    if (!mounted) return;
    final loggedIn = Firebase.apps.isNotEmpty &&
        FirebaseAuth.instance.currentUser != null;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
          builder: (_) => loggedIn ? const HomePage() : const LoginPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: teal,
      body: Stack(children: [
        // motif keranjang di latar
        Positioned.fill(
          child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4),
            itemCount: 40,
            itemBuilder: (_, i) => Transform.rotate(
              angle: i.isEven ? 0.4 : -0.4,
              child: Icon(Icons.shopping_basket,
                  size: 44, color: Colors.white.withValues(alpha: 0.07)),
            ),
          ),
        ),
        // logo muncul perlahan
        Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 1200),
            builder: (_, value, child) =>
                Opacity(opacity: value, child: child),
            child: const Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.storefront_rounded, size: 110, color: cream),
              SizedBox(height: 12),
              Text('NUSAMART',
                  style: TextStyle(
                      color: cream,
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2)),
              Text('Belanja Harian Tenang & Terpercaya',
                  style: TextStyle(color: cream)),
            ]),
          ),
        ),
      ]),
    );
  }
}