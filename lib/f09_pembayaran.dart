// F09 - Pembayaran Pesanan
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import 'common.dart';

class PaymentPage extends StatefulWidget {
  const PaymentPage({super.key, this.orderId});
  final int? orderId;
  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  final bank = TextEditingController();
  final sender = TextEditingController();
  Map? order;
  XFile? photo;
  Uint8List? photoBytes;
  DateTime deadline = DateTime.now();
  Timer? timer;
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
      final path = widget.orderId != null
          ? 'orders/${widget.orderId}'
          : 'orders/latest';
      final data = await api('GET', path);
      if (!mounted) return;
      final loaded = data is Map
          ? (data['order'] ?? data['data'] ?? data)
          : null;
      setState(() {
        order = loaded is Map ? loaded : null;
        if (order != null) {
          final secs = (order!['seconds_left'] as num?)?.toInt() ?? 86400;
          deadline = DateTime.now().add(Duration(seconds: secs));
        }
      });
      final statusNorm = _normalizeStatus(order?['status']);
      if (statusNorm == 'ditolak') await rejected();
    } catch (e) {
      if (mounted) toast(context, e);
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> rejected() async {
    final upload = await popup(
      context,
      title: 'Bukti Pembayaran Ditolak',
      message:
          'Alasan Admin: ${order!['reject_reason']}\nUnggah ulang sebelum batas waktu habis.',
      action: 'Unggah Ulang Bukti',
      cancel: 'Tutup',
      color: red,
    );
    if (upload && mounted) await pick();
  }

  Future<void> pick() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo),
              title: const Text('Galeri'),
              onTap: () => Navigator.pop(c, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Kamera'),
              onTap: () => Navigator.pop(c, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1000,
      imageQuality: 60,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (mounted) {
      setState(() {
        photo = file;
        photoBytes = bytes;
      });
    }
  }

  Future<void> submit() async {
    if (bank.text.trim().isEmpty ||
        sender.text.trim().isEmpty ||
        photo == null ||
        photoBytes == null) {
      return toast(context, 'Isi bank, nama pengirim, dan foto bukti', orange);
    }
    setState(() => busy = true);
    try {
      final req = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/orders/${order!['id']}/proof'),
      );
      req.fields['bank'] = bank.text.trim();
      req.fields['sender'] = sender.text.trim();
      req.files.add(
        http.MultipartFile.fromBytes(
          'proof',
          photoBytes!,
          filename: photo!.name,
        ),
      );
      await send(req);
      if (mounted) {
        setState(() {
          photo = null;
          photoBytes = null;
        });
      }
      await load();
    } catch (e) {
      if (mounted) toast(context, e);
    }
    if (mounted) setState(() => busy = false);
  }

  String get countdown {
    var s = deadline.difference(DateTime.now()).inSeconds;
    if (s < 0) s = 0;
    String two(int n) => '$n'.padLeft(2, '0');
    return '${two(s ~/ 3600)} : ${two(s % 3600 ~/ 60)} : ${two(s % 60)}';
  }

  List<Widget> form() => [
    Box(
      child: Row(
        children: [
          const Expanded(
            child: Text('Rekening Tujuan (BCA)\n5420-8812-9901'),
          ),
          TextButton(
            onPressed: () async {
              await Clipboard.setData(
                const ClipboardData(text: '542088129901'),
              );
              if (mounted) toast(context, 'Nomor rekening disalin', green);
            },
            child: const Text('Salin'),
          ),
        ],
      ),
    ),
    TextField(
      controller: bank,
      decoration: const InputDecoration(
        labelText: 'Bank Pengirim',
        border: OutlineInputBorder(),
      ),
    ),
    const SizedBox(height: 12),
    TextField(
      controller: sender,
      decoration: const InputDecoration(
        labelText: 'Nama Pengirim',
        border: OutlineInputBorder(),
      ),
    ),
    const SizedBox(height: 12),
    InkWell(
      onTap: pick,
      child: Box(
        child: Column(
          children: [
            Text(
              photo == null
                  ? 'Unggah Bukti Transfer'
                  : 'Terpilih: ${photo!.name}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: teal,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Text('Pilih dari Galeri atau Kamera (JPG/PNG)'),
          ],
        ),
      ),
    ),
    FilledButton(
      onPressed: busy ? null : submit,
      child: Text(busy ? 'Mengirim...' : 'Kirim Bukti Pembayaran'),
    ),
  ];

  String _normalizeStatus(dynamic raw) {
    final s = (raw ?? '').toString().trim().toLowerCase().replaceAll(' ', '_');
    if (s == 'pending_payment' || s == 'pending' || s == 'menunggu_pembayaran') {
      return 'menunggu_pembayaran';
    }
    if (s == 'rejected' || s == 'ditolak') {
      return 'ditolak';
    }
    if (s == 'waiting_verification' || s == 'menunggu_verifikasi') {
      return 'menunggu_verifikasi';
    }
    return s;
  }

  String _statusDisplay(dynamic raw) {
    switch (_normalizeStatus(raw)) {
      case 'menunggu_pembayaran':
        return 'Menunggu Pembayaran';
      case 'menunggu_verifikasi':
        return 'Menunggu Verifikasi';
      case 'ditolak':
        return 'Ditolak';
      default:
        return (raw ?? '-').toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = order;
    final statusNorm = _normalizeStatus(o?['status']);
    final canPay =
        o != null &&
        (statusNorm == 'menunggu_pembayaran' || statusNorm == 'ditolak') &&
        deadline.isAfter(DateTime.now());
    final orderNumber =
        o?['number']?.toString() ??
        o?['order_number']?.toString() ??
        'Belum ada pesanan';
    final total = o?['total'] is num
        ? o!['total'] as num
        : num.tryParse(o?['total']?.toString() ?? '') ?? 0;
    return Scaffold(
      appBar: Header('Pembayaran Pesanan', orderNumber),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : o == null
          ? const Center(child: Text('Belum ada pesanan'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Box(
                  color: const Color(0xFFFEF3C7),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        canPay
                            ? '${_statusDisplay(o['status'])} • Batas Waktu'
                            : _statusDisplay(o['status']),
                      ),
                      if (canPay)
                        Text(
                          countdown,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      Text(
                        rupiah(total),
                        style: const TextStyle(
                          color: teal,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                if (canPay) ...form(),
                if (statusNorm == 'menunggu_verifikasi')
                  const Box(
                    child: Text(
                      'Bukti pembayaran sudah dikirim dan sedang menunggu verifikasi admin.',
                    ),
                  ),
              ],
            ),
    );
  }
}
