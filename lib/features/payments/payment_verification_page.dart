// F10 - Verifikasi Pembayaran (Admin, Wesly)
import 'package:flutter/material.dart';

import '../../common.dart';
import '../catalog/catalog_page.dart' show unwrapData;

class PaymentModel {
  const PaymentModel({
    required this.id,
    required this.status,
    required this.amount,
    this.bankName,
    this.senderName,
    this.proofUrl,
    this.rejectionReason,
    this.verifiedAt,
    this.verifiedBy,
    this.orderNumber,
    this.orderStatus,
    this.orderTotal,
    this.customerName,
    this.customerEmail,
    this.customerPhone,
    this.addressSnapshot,
  });
  final int id;
  final String status;
  final num amount;
  final String? bankName, senderName, proofUrl, rejectionReason, verifiedAt;
  final String? verifiedBy, orderNumber, orderStatus;
  final num? orderTotal;
  final String? customerName, customerEmail, customerPhone, addressSnapshot;

  String get statusLabel => switch (status) {
    'approved' => 'Disetujui',
    'rejected' => 'Ditolak',
    _ => 'Menunggu Verifikasi',
  };

  factory PaymentModel.fromJson(Map<String, dynamic> j) {
    final order = (j['order'] as Map?) ?? const {};
    final user = (order['user'] as Map?) ?? const {};
    return PaymentModel(
      id: (j['id'] as num?)?.toInt() ?? 0,
      status: j['status']?.toString() ?? 'pending',
      amount: j['amount'] as num? ?? 0,
      bankName: j['bank_name']?.toString(),
      senderName: j['sender_name']?.toString(),
      proofUrl: j['proof_url']?.toString(),
      rejectionReason: j['rejection_reason']?.toString(),
      verifiedAt: j['verified_at']?.toString(),
      verifiedBy: j['verified_by']?.toString(),
      orderNumber: order['order_number']?.toString(),
      orderStatus: order['status']?.toString(),
      orderTotal: order['total'] as num?,
      customerName: user['name']?.toString(),
      customerEmail: user['email']?.toString(),
      customerPhone: user['phone']?.toString(),
      addressSnapshot: order['address_snapshot']?.toString(),
    );
  }
}

Widget paymentStatusChip(PaymentModel p) {
  final color = switch (p.status) {
    'approved' => green,
    'rejected' => red,
    _ => orange,
  };
  return Chip(
    label: Text(
      p.statusLabel,
      style: const TextStyle(color: Colors.white, fontSize: 11),
    ),
    backgroundColor: color,
    visualDensity: VisualDensity.compact,
  );
}

class PaymentVerificationPage extends StatefulWidget {
  const PaymentVerificationPage({super.key});
  @override
  State<PaymentVerificationPage> createState() =>
      _PaymentVerificationPageState();
}

class _PaymentVerificationPageState extends State<PaymentVerificationPage> {
  String _status = 'pending';
  List<PaymentModel> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = unwrapData(
        await api('GET', 'admin/payments?status=$_status'),
      ) as List;
      if (!mounted) return;
      setState(() {
        _items = data
            .map((e) => PaymentModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = '$e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F8),
      appBar: const Header(
        'Verifikasi Pembayaran',
        'Periksa bukti transfer pelanggan',
      ),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              children: [
                for (final s in [
                  ('pending', 'Menunggu Verifikasi'),
                  ('approved', 'Disetujui'),
                  ('rejected', 'Ditolak'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(s.$2),
                      selected: _status == s.$1,
                      selectedColor: teal,
                      labelStyle: TextStyle(
                        color: _status == s.$1 ? Colors.white : Colors.black87,
                      ),
                      onSelected: (_) {
                        setState(() => _status = s.$1);
                        _load();
                      },
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!),
                        const SizedBox(height: 12),
                        FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: teal),
                          onPressed: _load,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  )
                : _items.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.receipt_long_outlined,
                          size: 56,
                          color: Colors.black38,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Tidak Ada Pembayaran',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text('Belum ada pembayaran pada status ini.'),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _items.length,
                      itemBuilder: (c, i) {
                        final p = _items[i];
                        return InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () async {
                            final changed = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PaymentDetailPage(payment: p),
                              ),
                            );
                            if (changed == true) _load();
                          },
                          child: Box(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        p.customerName ??
                                            p.senderName ??
                                            'Pelanggan',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    paymentStatusChip(p),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${p.orderNumber ?? '-'} • ${p.bankName ?? '-'}',
                                  style: const TextStyle(color: Colors.black54),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  rupiah(p.amount),
                                  style: const TextStyle(
                                    color: teal,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class PaymentDetailPage extends StatefulWidget {
  const PaymentDetailPage({super.key, required this.payment});
  final PaymentModel payment;
  @override
  State<PaymentDetailPage> createState() => _PaymentDetailPageState();
}

class _PaymentDetailPageState extends State<PaymentDetailPage> {
  late PaymentModel _p = widget.payment;
  final _reason = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final data = unwrapData(await api('GET', 'admin/payments/${_p.id}'));
      if (mounted && data is Map) {
        setState(
          () => _p = PaymentModel.fromJson(Map<String, dynamic>.from(data)),
        );
      }
    } catch (_) {}
  }

  Future<void> _act(bool approve) async {
    if (!approve && _reason.text.trim().isEmpty) {
      return toast(context, 'Alasan penolakan wajib diisi');
    }
    final yes = await popup(
      context,
      title: approve ? 'Setujui Pembayaran?' : 'Tolak Bukti Pembayaran?',
      message: approve
          ? 'Pembayaran ${rupiah(_p.amount)} akan dinyatakan lunas dan pesanan diproses.'
          : 'Bukti transfer akan ditolak dengan alasan yang kamu tulis.',
      action: approve ? 'Ya, Setujui' : 'Ya, Tolak',
      cancel: 'Batal',
      color: approve ? green : red,
    );
    if (!yes) return;
    setState(() => _busy = true);
    try {
      await api(
        'POST',
        'admin/payments/${_p.id}/${approve ? 'approve' : 'reject'}',
        approve ? null : {'reason': _reason.text.trim()},
      );
      if (!mounted) return;
      toast(
        context,
        approve ? 'Pembayaran disetujui' : 'Pembayaran ditolak',
        green,
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        toast(context, e);
      }
    }
  }

  void _zoomProof() {
    if (_p.proofUrl == null || _p.proofUrl!.isEmpty) return;
    showDialog(
      context: context,
      builder: (c) => Dialog(
        child: InteractiveViewer(
          minScale: 0.5,
          maxScale: 4,
          child: Image.network(_p.proofUrl!, fit: BoxFit.contain),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = _p;
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F8),
      appBar: const Header('Detail Pembayaran', 'Verifikasi bukti transfer'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Box(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${p.customerName ?? p.senderName ?? 'Pelanggan'} • ${p.bankName ?? '-'}',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    paymentStatusChip(p),
                  ],
                ),
                const SizedBox(height: 8),
                Text('Pesanan: ${p.orderNumber ?? '-'}'),
                if (p.customerEmail != null) Text('Email: ${p.customerEmail}'),
                if (p.customerPhone != null)
                  Text('Telepon: ${p.customerPhone}'),
                if (p.addressSnapshot != null)
                  Text('Alamat: ${p.addressSnapshot}'),
                const Divider(height: 24),
                Row(
                  children: [
                    const Expanded(child: Text('Tagihan')),
                    Text(
                      rupiah(p.orderTotal ?? p.amount),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                Row(
                  children: [
                    const Expanded(child: Text('Jumlah Transfer')),
                    Text(
                      rupiah(p.amount),
                      style: const TextStyle(
                        color: teal,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                if (p.verifiedBy != null)
                  Text('Diverifikasi oleh: ${p.verifiedBy}'),
                if (p.rejectionReason != null &&
                    p.rejectionReason!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Alasan penolakan: ${p.rejectionReason}',
                    style: const TextStyle(color: red),
                  ),
                ],
              ],
            ),
          ),
          Box(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Bukti Transfer',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                if (p.proofUrl != null && p.proofUrl!.isNotEmpty)
                  GestureDetector(
                    onTap: _zoomProof,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        p.proofUrl!,
                        height: 260,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox(
                          height: 160,
                          child: Center(
                            child: Text('Gambar bukti gagal dimuat'),
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  const Text('Tidak ada gambar bukti transfer.'),
                const SizedBox(height: 6),
                const Text(
                  'Ketuk gambar untuk memperbesar.',
                  style: TextStyle(color: Colors.black54, fontSize: 12),
                ),
              ],
            ),
          ),
          if (p.status == 'pending') ...[
            Box(
              child: TextField(
                controller: _reason,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Catatan / Alasan Penolakan (wajib jika tolak)',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: red,
                      side: const BorderSide(color: red),
                    ),
                    onPressed: _busy ? null : () => _act(false),
                    child: const Text('Tolak Bukti'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: green),
                    onPressed: _busy ? null : () => _act(true),
                    child: const Text('Setujui Bayar'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
