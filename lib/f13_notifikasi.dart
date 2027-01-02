// F13 - Notifikasi (push notification dan pusat notifikasi)
import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import 'common.dart';

// Push notification (FCM). Saat aplikasi ditutup atau layar terkunci,
// Android sendiri yang menampilkan notifikasinya.
class Push {
  static final List<StreamSubscription> _subs = [];

  static Future<void> start({
    required VoidCallback onMessage, // pesan masuk saat aplikasi terbuka
    required VoidCallback onOpen, // notifikasi diketuk
  }) async {
    stop();
    try {
      final fcm = FirebaseMessaging.instance;
      await fcm.requestPermission();
      _subs.addAll([
        fcm.onTokenRefresh.listen(_save),
        FirebaseMessaging.onMessage.listen((_) => onMessage()),
        FirebaseMessaging.onMessageOpenedApp.listen((_) => onOpen()),
      ]);
      final token = await fcm.getToken();
      if (token != null) await _save(token);
      if (await fcm.getInitialMessage() != null) onOpen();
    } catch (e) {
      debugPrint('Push belum aktif: $e');
    }
  }

  static Future<void> _save(String token) async {
    try {
      await api('POST', 'device-token', {'token': token});
    } catch (e) {
      debugPrint('Token push gagal disimpan: $e');
    }
  }

  static void stop() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
  }

  // Saat keluar akun: HP ini tidak menerima notifikasi akun itu lagi
  static Future<void> forget() async {
    stop();
    try {
      await FirebaseMessaging.instance.deleteToken();
    } catch (e) {
      debugPrint('Token push gagal dihapus: $e');
    }
  }
}

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key, required this.onRead});
  final VoidCallback onRead;
  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  List items = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final res = await api('GET', 'notifications');
      final List data = res is List
          ? res
          : (res is Map && res['data'] is List
                ? res['data'] as List
                : (res is Map && res['notifications'] is List
                      ? res['notifications'] as List
                      : const []));
      if (mounted) setState(() => items = data);
    } catch (e) {
      if (mounted) toast(context, e);
    }
  }

  Future<void> readAll() async {
    try {
      await api('POST', 'notifications/read');
      await load();
      widget.onRead();
    } catch (e) {
      if (mounted) toast(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: Header('Notifikasi', 'Riwayat pembaruan pesanan',
          action: TextButton(
              onPressed: readAll, child: const Text('Tandai Dibaca'))),
      body: RefreshIndicator(
        onRefresh: load,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          if (items.isEmpty) const Text('Belum ada notifikasi'),
          for (final n in items)
            Box(
              color: n['read_at'] == null
                  ? const Color(0xFFF0FDFA)
                  : Colors.white,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(n['title'],
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(n['body']),
                  ]),
            ),
        ]),
      ),
    );
  }
}
