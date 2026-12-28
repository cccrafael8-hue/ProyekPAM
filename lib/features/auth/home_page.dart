import 'dart:async';

import 'package:flutter/material.dart';

import '../../common.dart';
import '../../core/constants/app_colors.dart';
import '../../f07_keranjang.dart';
import '../../f09_pembayaran.dart';
import '../../f13_notifikasi.dart';
import 'auth_service.dart';
import 'login_page.dart';

/// Beranda pelanggan: Keranjang (F07), Pesanan (F09), Notifikasi (F13),
/// dan Akun. Katalog (F05) bagian teman.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int tab = 0;
  int? lastId;
  int unread = 0;
  bool checking = false;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    check();
    Push.start(
      onMessage: check,
      onOpen: () {
        if (mounted) setState(() => tab = 2); // buka tab Notifikasi
      },
    );
    // Cek notifikasi baru setiap 5 detik
    timer = Timer.periodic(const Duration(seconds: 5), (_) => check());
  }

  @override
  void dispose() {
    timer?.cancel();
    Push.stop();
    super.dispose();
  }

  Future<void> check() async {
    if (checking) return; // jangan dobel
    checking = true;
    try {
      final List data = await api('GET', 'notifications');
      if (!mounted) return;
      final int newest = data.isEmpty ? 0 : data.first['id'];
      if (lastId != null && newest > lastId!) {
        toast(context, '${data.first['title']}\n${data.first['body']}', teal);
      }
      lastId = newest;
      setState(
          () => unread = data.where((n) => n['read_at'] == null).length);
    } catch (_) {
      // coba lagi 5 detik kemudian
    } finally {
      checking = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      CartPage(onOrdered: () => setState(() => tab = 1)),
      const PaymentPage(),
      NotificationPage(onRead: check),
      const _AccountPage(),
    ];
    return Scaffold(
      body: pages[tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: [
          const NavigationDestination(
              icon: Icon(Icons.shopping_cart), label: 'Keranjang'),
          const NavigationDestination(
              icon: Icon(Icons.receipt_long), label: 'Pesanan'),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              child: const Icon(Icons.notifications),
            ),
            label: 'Notifikasi',
          ),
          const NavigationDestination(icon: Icon(Icons.person), label: 'Akun'),
        ],
      ),
    );
  }
}

class _AccountPage extends StatelessWidget {
  const _AccountPage();

  Future<void> _logout(BuildContext context) async {
    await Push.forget();
    await AuthService().logout();
    if (!context.mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;
    return Scaffold(
      appBar: AppBar(title: const Text('Akun')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 36,
                backgroundColor: AppColors.primarySoft,
                foregroundImage:
                    (user?.photoUrl != null && user!.photoUrl!.isNotEmpty)
                    ? NetworkImage(user.photoUrl!)
                    : null,
                child: const Icon(
                  Icons.person,
                  size: 36,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                user?.name.isNotEmpty == true ? user!.name : 'Pelanggan',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              if (user != null) ...[
                const SizedBox(height: 4),
                Text(
                  user.email,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 8),
                Chip(
                  label: Text(user.roleLabel),
                  backgroundColor: AppColors.primarySoft,
                  side: BorderSide.none,
                ),
              ],
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: () => _logout(context),
                icon: const Icon(Icons.logout),
                label: const Text('Keluar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
