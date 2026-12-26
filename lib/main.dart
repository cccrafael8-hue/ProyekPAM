import 'dart:async';

import 'package:flutter/material.dart';

import 'common.dart';
import 'f03_kategori.dart';
import 'f07_keranjang.dart';
import 'f09_pembayaran.dart';
import 'f13_notifikasi.dart';

void main() => runApp(MaterialApp(
      title: 'NusaMart',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme:
            ColorScheme.fromSeed(seedColor: teal).copyWith(primary: teal),
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
      ),
      home: const Home(),
    ));

// Menu sementara sampai login dan beranda dari teman kelompok jadi
class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int tab = 0;
  int? lastId;
  int unread = 0;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    check();
    timer = Timer.periodic(const Duration(seconds: 5), (_) => check());
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> check() async {
    try {
      final List data = await api('GET', 'notifications');
      if (!mounted) return;
      final int newest = data.isEmpty ? 0 : data.first['id'];
      if (lastId != null && newest > lastId!) {
        toast(context, '${data.first['title']}\n${data.first['body']}', teal);
      }
      lastId = newest;
      setState(() =>
          unread = data.where((n) => n['read_at'] == null).length);
    } catch (_) {
      // coba lagi 5 detik kemudian
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      const CategoryPage(),
      CartPage(onOrdered: () => setState(() => tab = 2)),
      const PaymentPage(),
      NotificationPage(onRead: check),
    ];
    return Scaffold(
      body: pages[tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: [
          const NavigationDestination(
              icon: Icon(Icons.category), label: 'Kategori'),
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
        ],
      ),
    );
  }
}
