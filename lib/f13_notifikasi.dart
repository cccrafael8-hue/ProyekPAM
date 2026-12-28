// F13 - Notifikasi (pusat notifikasi di dalam aplikasi)
import 'package:flutter/material.dart';

import 'common.dart';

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
      final List data = await api('GET', 'notifications');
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
