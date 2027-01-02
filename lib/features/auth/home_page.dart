import 'dart:async';

import 'package:flutter/material.dart';

import '../../common.dart';
import '../catalog/catalog_page.dart';
import '../profile/profile_page.dart';
import '../../f07_keranjang.dart';
import '../../f13_notifikasi.dart';
import '../orders/pages/customer_orders_page.dart';

/// Beranda pelanggan: Katalog (F05), Keranjang (F07), Pesanan (F12),
/// Notifikasi (F13), dan Akun & Profil (F02).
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
        if (mounted) setState(() => tab = 3); // buka tab Notifikasi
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
      final res = await api('GET', 'notifications');
      final List data = res is List
          ? res
          : (res is Map && res['data'] is List
                ? res['data'] as List
                : (res is Map && res['notifications'] is List
                      ? res['notifications'] as List
                      : const []));
      if (!mounted) return;
      final int newest = data.isEmpty
          ? 0
          : ((data.first['id'] as num?)?.toInt() ?? 0);
      if (lastId != null && newest > lastId!) {
        toast(
          context,
          '${data.first['title'] ?? 'Notifikasi Baru'}\n${data.first['body'] ?? ''}',
          teal,
        );
      }
      lastId = newest;
      setState(
        () => unread = data.where((n) {
          if (n is! Map) return false;
          if (n.containsKey('read_at')) return n['read_at'] == null;
          if (n.containsKey('is_read')) {
            return n['is_read'] == false || n['is_read'] == 0;
          }
          return false;
        }).length,
      );
    } catch (_) {
      // coba lagi 5 detik kemudian
    } finally {
      checking = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      const CatalogPage(),
      CartPage(
        onOrdered: () => setState(() => tab = 2),
        onBrowseCatalog: () => setState(() => tab = 0),
      ),
      CustomerOrdersPage(
        onStartShopping: () => setState(() => tab = 0),
      ),
      NotificationPage(onRead: check),
      const ProfilePage(),
    ];
    return Scaffold(
      body: pages[tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.home), label: 'Beranda'),
          const NavigationDestination(
            icon: Icon(Icons.shopping_cart),
            label: 'Keranjang',
          ),
          const NavigationDestination(
            icon: Icon(Icons.receipt_long),
            label: 'Pesanan',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: unread > 0,
              backgroundColor: red,
              label: Text(
                unread > 99 ? '99+' : '$unread',
                style: const TextStyle(color: Colors.white, fontSize: 10),
              ),
              child: const Icon(Icons.notifications_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: unread > 0,
              backgroundColor: red,
              label: Text(
                unread > 99 ? '99+' : '$unread',
                style: const TextStyle(color: Colors.white, fontSize: 10),
              ),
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
