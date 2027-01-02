// F15 - Unduh Invoice (Wesly)
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../common.dart';
import '../auth/auth_service.dart';
import '../catalog/catalog_page.dart' show unwrapData;
import '../orders/models/admin_order_model.dart';
import '../orders/services/customer_order_service.dart';
import '../orders/widgets/order_status_chip.dart';

import 'package:share_plus/share_plus.dart';

class InvoiceItem {
  const InvoiceItem({
    required this.productName,
    required this.quantity,
    required this.price,
    required this.subtotal,
  });
  final String productName;
  final int quantity;
  final num price, subtotal;
  factory InvoiceItem.fromJson(Map<String, dynamic> j) => InvoiceItem(
    productName: j['product_name']?.toString() ?? '',
    quantity: (j['quantity'] as num?)?.toInt() ?? 0,
    price: j['price'] as num? ?? 0,
    subtotal: j['subtotal'] as num? ?? 0,
  );
}

class InvoiceModel {
  const InvoiceModel({
    required this.invoiceNumber,
    required this.date,
    required this.orderNumber,
    this.orderStatus,
    this.paymentStatus,
    this.customerName,
    this.customerEmail,
    this.customerPhone,
    this.address,
    this.courier,
    this.items = const [],
    required this.subtotal,
    required this.shippingCost,
    required this.total,
  });
  final String invoiceNumber, date, orderNumber;
  final String? orderStatus, paymentStatus;
  final String? customerName, customerEmail, customerPhone, address, courier;
  final List<InvoiceItem> items;
  final num subtotal, shippingCost, total;

  factory InvoiceModel.fromJson(Map<String, dynamic> j) {
    final c = (j['customer'] as Map?) ?? const {};
    return InvoiceModel(
      invoiceNumber: j['invoice_number']?.toString() ?? '',
      date: j['date']?.toString() ?? '',
      orderNumber: j['order_number']?.toString() ?? '',
      orderStatus: j['order_status']?.toString(),
      paymentStatus: j['payment_status']?.toString(),
      customerName: c['name']?.toString(),
      customerEmail: c['email']?.toString(),
      customerPhone: c['phone']?.toString(),
      address: j['address']?.toString(),
      courier: j['courier']?.toString(),
      items: ((j['items'] as List?) ?? const [])
          .map((e) => InvoiceItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      subtotal: j['subtotal'] as num? ?? 0,
      shippingCost: j['shipping_cost'] as num? ?? 0,
      total: j['total'] as num? ?? 0,
    );
  }

  factory InvoiceModel.fromOrder(AdminOrder o) {
    final user = AuthService.currentUser;
    final created = o.createdAt;
    final dateStr = created != null
        ? '${created.day.toString().padLeft(2, '0')}/${created.month.toString().padLeft(2, '0')}/${created.year}'
        : '-';
    final items = o.items
        .map(
          (i) => InvoiceItem(
            productName: i.productName,
            quantity: i.quantity,
            price: i.price,
            subtotal: i.subtotal,
          ),
        )
        .toList();
    final computedSubtotal =
        o.subtotal ?? items.fold<num>(0, (sum, i) => sum + i.subtotal);
    return InvoiceModel(
      invoiceNumber: 'INV-${o.orderNumber}',
      date: dateStr,
      orderNumber: o.orderNumber,
      orderStatus: o.status,
      paymentStatus: o.status == OrderStatus.menungguPembayaran
          ? 'PENDING'
          : o.status == OrderStatus.menungguVerifikasi
          ? 'MENUNGGU VERIFIKASI'
          : o.status == OrderStatus.dibatalkan
          ? 'DIBATALKAN'
          : 'LUNAS',
      customerName: o.customerName ?? user?.name,
      customerEmail: o.customerEmail ?? user?.email,
      address: o.addressSummary,
      courier: o.courier,
      items: items,
      subtotal: computedSubtotal,
      shippingCost:
          o.shippingCost ?? (o.total - computedSubtotal).clamp(0, o.total),
      total: o.total,
    );
  }

  bool get isPaid {
    final p = (paymentStatus ?? '').toUpperCase();
    final s = (orderStatus ?? '').toLowerCase();
    if (p == 'LUNAS' || p == 'PAID') return true;
    return s == OrderStatus.diproses ||
        s == OrderStatus.dikirim ||
        s == OrderStatus.selesai;
  }

  String get badgeLabel {
    if (isPaid) return 'LUNAS';
    final s = (orderStatus ?? '').toLowerCase();
    if (s == OrderStatus.menungguVerifikasi) return 'VERIFIKASI';
    if (s == OrderStatus.dibatalkan) return 'DIBATALKAN';
    return 'PENDING';
  }
}

Future<Uint8List> buildInvoicePdf(InvoiceModel inv) async {
  final doc = pw.Document();
  pw.Widget row(String a, String b, {bool bold = false}) => pw.Row(
    children: [
      pw.Expanded(
        child: pw.Text(
          a,
          style: pw.TextStyle(fontWeight: bold ? pw.FontWeight.bold : null),
        ),
      ),
      pw.Text(
        b,
        style: pw.TextStyle(fontWeight: bold ? pw.FontWeight.bold : null),
      ),
    ],
  );
  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      build: (c) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            children: [
              pw.Expanded(
                child: pw.Text(
                  'INVOICE NUSAMART',
                  style: pw.TextStyle(
                    fontSize: 22,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: pw.BoxDecoration(
                  color: inv.isPaid
                      ? PdfColors.green100
                      : inv.badgeLabel == 'DIBATALKAN'
                      ? PdfColors.red100
                      : PdfColors.amber100,
                  borderRadius: pw.BorderRadius.circular(12),
                ),
                child: pw.Text(
                  inv.badgeLabel,
                  style: pw.TextStyle(
                    color: inv.isPaid
                        ? PdfColors.green800
                        : inv.badgeLabel == 'DIBATALKAN'
                        ? PdfColors.red800
                        : PdfColors.amber900,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          row('Nomor Invoice', inv.invoiceNumber),
          row('Tanggal', inv.date),
          row('Nomor Pesanan', inv.orderNumber),
          if (inv.courier != null) row('Kurir', inv.courier!),
          pw.SizedBox(height: 16),
          pw.Text(
            'Ditagihkan kepada',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          pw.Text(inv.customerName ?? '-'),
          if (inv.customerEmail != null) pw.Text(inv.customerEmail!),
          if (inv.customerPhone != null) pw.Text(inv.customerPhone!),
          if (inv.address != null) pw.Text(inv.address!),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headers: ['Produk', 'Qty', 'Harga', 'Subtotal'],
            data: inv.items.isNotEmpty
                ? [
                    for (final i in inv.items)
                      [
                        i.productName,
                        '${i.quantity}',
                        rupiah(i.price),
                        rupiah(i.subtotal),
                      ],
                  ]
                : [
                    [
                      'Pesanan ${inv.orderNumber}',
                      '1',
                      rupiah(inv.subtotal),
                      rupiah(inv.subtotal),
                    ],
                  ],
          ),
          pw.SizedBox(height: 16),
          row('Subtotal', rupiah(inv.subtotal)),
          row('Ongkir', rupiah(inv.shippingCost)),
          pw.Divider(),
          row(
            inv.isPaid ? 'Total Dibayar' : 'Total Tagihan',
            rupiah(inv.total),
            bold: true,
          ),
          pw.SizedBox(height: 24),
          pw.Text('Terima kasih sudah berbelanja di NusaMart.'),
        ],
      ),
    ),
  );
  return doc.save();
}

class InvoicePage extends StatefulWidget {
  const InvoicePage({super.key, required this.orderId, this.order});
  final int orderId;
  final AdminOrder? order;
  @override
  State<InvoicePage> createState() => _InvoicePageState();
}

class _InvoicePageState extends State<InvoicePage> {
  InvoiceModel? _inv;
  bool _loading = true, _downloading = false;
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
        await api('GET', 'orders/${widget.orderId}/invoice'),
      );
      if (!mounted) return;
      setState(() {
        _inv = InvoiceModel.fromJson(Map<String, dynamic>.from(data));
        _loading = false;
      });
    } catch (e) {
      // Jika endpoint invoice belum tersedia / menolak pesanan pending,
      // bangun invoice PDF langsung dari data pesanan.
      if (widget.order != null) {
        if (!mounted) return;
        setState(() {
          _inv = InvoiceModel.fromOrder(widget.order!);
          _loading = false;
        });
        return;
      }
      try {
        final detail = await CustomerOrderService().getOrderDetail(
          widget.orderId,
        );
        if (!mounted) return;
        setState(() {
          _inv = InvoiceModel.fromOrder(detail);
          _loading = false;
        });
      } catch (_) {
        if (mounted) {
          setState(() {
            _loading = false;
            _error = '$e';
          });
        }
      }
    }
  }

  Future<void> _download() async {
    final inv = _inv;
    if (inv == null) return;
    setState(() => _downloading = true);
    try {
      final bytes = await buildInvoicePdf(inv);
      final dir = await getApplicationDocumentsDirectory();
      final safeName = inv.invoiceNumber.replaceAll(
        RegExp(r'[^A-Za-z0-9_-]'),
        '_',
      );
      final file = File('${dir.path}/INV_$safeName.pdf');
      await file.writeAsBytes(bytes, flush: true);
      final savedBytes = await file.readAsBytes();
      final sizeKb = (savedBytes.length / 1024).toStringAsFixed(1);
      if (!mounted) return;
      setState(() => _downloading = false);
      await showDialog(
        context: context,
        builder: (c) => AlertDialog(
          icon: const Icon(Icons.picture_as_pdf, color: teal, size: 40),
          title: const Text(
            'Invoice PDF Tersimpan',
            textAlign: TextAlign.center,
          ),
          content: Text(
            'Ukuran: $sizeKb KB\nTersimpan di:\n${file.path}',
            textAlign: TextAlign.center,
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            OutlinedButton(
              onPressed: () async {
                Navigator.pop(c);
                await SharePlus.instance.share(
                  ShareParams(
                    files: [XFile(file.path, mimeType: 'application/pdf')],
                  ),
                );
              },
              child: const Text('Buka PDF'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: teal),
              onPressed: () async {
                Navigator.pop(c);
                await Printing.sharePdf(
                  bytes: savedBytes,
                  filename: 'INV_$safeName.pdf',
                );
              },
              child: const Text('Bagikan'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _downloading = false);
        toast(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final inv = _inv;
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F8),
      appBar: const Header('Invoice Pesanan', 'Pratinjau dan unduh invoice'),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null || inv == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.receipt_long_outlined,
                      size: 56,
                      color: Colors.black38,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _error ?? 'Invoice tidak tersedia',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Invoice hanya bisa diunduh setelah pembayaran disetujui admin.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: teal),
                      onPressed: _load,
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Box(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'INVOICE NUSAMART',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: teal,
                              ),
                            ),
                          ),
                          Chip(
                            label: Text(
                              inv.badgeLabel,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                              ),
                            ),
                            backgroundColor: inv.isPaid
                                ? green
                                : inv.badgeLabel == 'DIBATALKAN'
                                ? red
                                : orange,
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _row('Nomor Invoice', inv.invoiceNumber),
                      _row('Tanggal', inv.date),
                      _row('Nomor Pesanan', inv.orderNumber),
                      if (inv.courier != null) _row('Kurir', inv.courier!),
                      const Divider(height: 28),
                      Text(
                        inv.customerName ?? '-',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      if (inv.address != null) Text(inv.address!),
                      if (inv.customerEmail != null) Text(inv.customerEmail!),
                      const Divider(height: 28),
                      for (final i in inv.items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text('${i.productName} x${i.quantity}'),
                              ),
                              Text(rupiah(i.subtotal)),
                            ],
                          ),
                        ),
                      const Divider(height: 28),
                      _row('Subtotal', rupiah(inv.subtotal)),
                      _row('Ongkir', rupiah(inv.shippingCost)),
                      _row(
                        inv.isPaid ? 'Total Dibayar' : 'Total Tagihan',
                        rupiah(inv.total),
                        bold: true,
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: teal),
                    onPressed: _downloading ? null : _download,
                    icon: const Icon(Icons.download),
                    label: Text(
                      _downloading ? 'Membuat PDF...' : 'Download Invoice',
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _row(String a, String b, {bool bold = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        Expanded(child: Text(a)),
        Text(
          b,
          style: TextStyle(
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            color: bold ? teal : null,
          ),
        ),
      ],
    ),
  );
}

/// Halaman pilih pesanan yang sudah sukses / lunas untuk mengunduh invoice PDF.
class InvoicePickerPage extends StatefulWidget {
  const InvoicePickerPage({super.key, this.service});
  final CustomerOrderService? service;

  @override
  State<InvoicePickerPage> createState() => _InvoicePickerPageState();
}

class _InvoicePickerPageState extends State<InvoicePickerPage> {
  late final CustomerOrderService _service =
      widget.service ?? CustomerOrderService();
  List<AdminOrder> _completedOrders = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  bool _isSucceeded(AdminOrder order) {
    final s = order.status.toLowerCase();
    return s == OrderStatus.diproses ||
        s == OrderStatus.dikirim ||
        s == OrderStatus.selesai ||
        s.contains('paid') ||
        s.contains('lunas') ||
        s.contains('sukses') ||
        s.contains('success') ||
        s.contains('completed');
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final all = await _service.getOrders();
      if (!mounted) return;
      setState(() {
        _completedOrders = all.where(_isSucceeded).toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  void _openInvoice(AdminOrder order) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => InvoicePage(orderId: order.id, order: order),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F8),
      appBar: const Header(
        'Download Invoice',
        'Pilih pesanan yang sudah sukses / lunas',
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: teal),
                      onPressed: _load,
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            )
          : _completedOrders.isEmpty
          ? RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(32),
                children: const [
                  SizedBox(height: 60),
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 56,
                    color: Colors.black38,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Belum Ada Pesanan Sukses',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Invoice hanya tersedia untuk pesanan yang pembayarannya sudah diverifikasi / selesai.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.black54),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _completedOrders.length,
                itemBuilder: (_, i) {
                  final o = _completedOrders[i];
                  final created = o.createdAt;
                  final dateText = created != null
                      ? '${created.day.toString().padLeft(2, '0')}/${created.month.toString().padLeft(2, '0')}/${created.year}'
                      : null;
                  return Box(
                    child: InkWell(
                      onTap: () => _openInvoice(o),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  o.orderNumber,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14.5,
                                  ),
                                ),
                              ),
                              OrderStatusChip(
                                status: o.status,
                                label: o.statusLabel,
                              ),
                            ],
                          ),
                          if (dateText != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              dateText,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  rupiah(o.total),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: teal,
                                  ),
                                ),
                              ),
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: teal,
                                  visualDensity: VisualDensity.compact,
                                ),
                                onPressed: () => _openInvoice(o),
                                icon: const Icon(Icons.download, size: 16),
                                label: const Text(
                                  'Download Invoice',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
