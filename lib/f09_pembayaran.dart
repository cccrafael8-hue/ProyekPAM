// F09 - Pembayaran Pesanan
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import 'common.dart';

class PaymentPage extends StatefulWidget {
  const PaymentPage({super.key});
  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  final bank = TextEditingController();
  final sender = TextEditingController();
  Map? order;
  XFile? photo;
  DateTime deadline = DateTime.now();
  Timer? timer;
  String method = 'manual';
  bool loading = true;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    load();
    timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    timer?.cancel();
    bank.dispose();
    sender.dispose();
    super.dispose();
  }

  Future<void> load() async {
    try {
      final data = await api('GET', 'orders/latest');
      if (!mounted) return;
      setState(() {
        order = data['order'];
        if (order != null) {
          deadline = DateTime.now()
              .add(Duration(seconds: order!['seconds_left']));
        }
      });
      if (order?['status'] == 'Ditolak') await rejected();
    } catch (e) {
      if (mounted) toast(context, e);
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> rejected() async {
    final upload = await popup(context,
        title: 'Bukti Pembayaran Ditolak',
        message:
            'Alasan Admin: ${order!['reject_reason']}\nUnggah ulang sebelum batas waktu habis.',
        action: 'Unggah Ulang Bukti',
        cancel: 'Tutup',
        color: red);
    if (upload && mounted) await pick();
  }

  Future<void> pick() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
              leading: const Icon(Icons.photo),
              title: const Text('Galeri'),
              onTap: () => Navigator.pop(c, ImageSource.gallery)),
          ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Kamera'),
              onTap: () => Navigator.pop(c, ImageSource.camera)),
        ]),
      ),
    );
    if (source == null) return;
    final file = await ImagePicker()
        .pickImage(source: source, maxWidth: 1000, imageQuality: 60);
    if (mounted && file != null) setState(() => photo = file);
  }

  Future<void> submit() async {
    if (bank.text.trim().isEmpty ||
        sender.text.trim().isEmpty ||
        photo == null) {
      return toast(context, 'Isi bank, nama pengirim, dan foto bukti', orange);
    }
    setState(() => busy = true);
    try {
      final req = http.MultipartRequest(
          'POST', Uri.parse('$baseUrl/orders/${order!['id']}/proof'));
      req.fields['bank'] = bank.text.trim();
      req.fields['sender'] = sender.text.trim();
      req.files.add(await http.MultipartFile.fromPath('proof', photo!.path));
      await send(req);
      if (mounted) setState(() => photo = null);
      await load();
    } catch (e) {
      if (mounted) toast(context, e);
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> verify(bool approve) async {
    try {
      await api('POST', 'orders/${order!['id']}/verify', {
        'approve': approve,
        if (!approve) 'reason': 'Nominal transfer tidak sesuai tagihan',
      });
      await load();
    } catch (e) {
      if (mounted) toast(context, e);
    }
  }

  String get countdown {
    var s = deadline.difference(DateTime.now()).inSeconds;
    if (s < 0) s = 0;
    String two(int n) => '$n'.padLeft(2, '0');
    return '${two(s ~/ 3600)} : ${two(s % 3600 ~/ 60)} : ${two(s % 60)}';
  }

  List<Widget> form() => [
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'manual', label: Text('Transfer Manual')),
            ButtonSegment(value: 'midtrans', label: Text('Midtrans Snap')),
          ],
          selected: {method},
          onSelectionChanged: (v) => setState(() => method = v.first),
        ),
        const SizedBox(height: 12),
        if (method == 'midtrans')
          const Box(child: Text('Midtrans Snap belum tersedia.'))
        else ...[
          Box(
            child: Row(children: [
              const Expanded(
                child: Text('Rekening Tujuan (BCA)\n5420-8812-9901'),
              ),
              TextButton(
                onPressed: () async {
                  await Clipboard.setData(
                      const ClipboardData(text: '542088129901'));
                  if (mounted) toast(context, 'Nomor rekening disalin', green);
                },
                child: const Text('Salin'),
              ),
            ]),
          ),
          TextField(
              controller: bank,
              decoration: const InputDecoration(
                  labelText: 'Bank Pengirim', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(
              controller: sender,
              decoration: const InputDecoration(
                  labelText: 'Nama Pengirim', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          InkWell(
            onTap: pick,
            child: Box(
              child: Column(children: [
                Text(
                    photo == null
                        ? 'Unggah Bukti Transfer'
                        : 'Terpilih: ${photo!.name}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: teal, fontWeight: FontWeight.bold)),
                const Text('Pilih dari Galeri atau Kamera (JPG/PNG)'),
              ]),
            ),
          ),
          FilledButton(
            onPressed: busy ? null : submit,
            child: Text(busy ? 'Mengirim...' : 'Kirim Bukti Pembayaran'),
          ),
        ],
      ];

  @override
  Widget build(BuildContext context) {
    final o = order;
    final canPay = o != null &&
        (o['status'] == 'Menunggu Pembayaran' || o['status'] == 'Ditolak') &&
        deadline.isAfter(DateTime.now());
    return Scaffold(
      appBar: Header('Pembayaran Pesanan', o?['number'] ?? 'Belum ada pesanan'),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : o == null
              ? const Center(child: Text('Belum ada pesanan'))
              : ListView(padding: const EdgeInsets.all(16), children: [
                  Box(
                    color: const Color(0xFFFEF3C7),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(canPay
                              ? '${o['status']} • Batas Waktu'
                              : o['status']),
                          if (canPay)
                            Text(countdown,
                                style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold)),
                          Text(rupiah(o['total']),
                              style: const TextStyle(
                                  color: teal, fontWeight: FontWeight.bold)),
                        ]),
                  ),
                  if (canPay) ...form(),
                  if (o['status'] == 'Menunggu Verifikasi') ...[
                    const Text('Simulasi Admin (untuk uji coba, aslinya F10)'),
                    const SizedBox(height: 8),
                    FilledButton(
                        onPressed: () => verify(true),
                        child: const Text('Setujui')),
                    OutlinedButton(
                        onPressed: () => verify(false),
                        child: const Text('Tolak')),
                  ],
                ]),
    );
  }
}
