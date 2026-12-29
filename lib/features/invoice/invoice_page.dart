// F15 - Unduh Invoice (Wesly)
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../common.dart';
import '../catalog/catalog_page.dart' show unwrapData;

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
                  color: PdfColors.green100,
                  borderRadius: pw.BorderRadius.circular(12),
                ),
                child: pw.Text(
                  'LUNAS',
                  style: pw.TextStyle(
                    color: PdfColors.green800,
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
            data: [
              for (final i in inv.items)
                [
                  i.productName,
                  '${i.quantity}',
                  rupiah(i.price),
                  rupiah(i.subtotal),
                ],
            ],
          ),
          pw.SizedBox(height: 16),
          row('Subtotal', rupiah(inv.subtotal)),
          row('Ongkir', rupiah(inv.shippingCost)),
          pw.Divider(),
          row('Total Dibayar', rupiah(inv.total), bold: true),
          pw.SizedBox(height: 24),
          pw.Text('Terima kasih sudah berbelanja di NusaMart.'),
        ],
      ),
    ),
  );
  return doc.save();
}

class InvoicePage extends StatefulWidget {
  const InvoicePage({super.key, required this.orderId});
  final int orderId;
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
      if (mounted) {
        setState(() {
          _loading = false;
          _error = '$e';
        });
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
            'File tersimpan di:\n${file.path}',
            textAlign: TextAlign.center,
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            OutlinedButton(
              onPressed: () async {
                Navigator.pop(c);
                await Printing.layoutPdf(
                  onLayout: (_) async => bytes,
                  name: 'INV_$safeName.pdf',
                );
              },
              child: const Text('Buka PDF Viewer'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: teal),
              onPressed: () async {
                Navigator.pop(c);
                await Printing.sharePdf(
                  bytes: bytes,
                  filename: 'INV_$safeName.pdf',
                );
              },
              child: const Text('Bagikan File'),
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
                          const Chip(
                            label: Text(
                              'LUNAS',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                              ),
                            ),
                            backgroundColor: green,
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
                      _row('Total Dibayar', rupiah(inv.total), bold: true),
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
                      _downloading ? 'Membuat PDF...' : 'Unduh Invoice (PDF)',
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
