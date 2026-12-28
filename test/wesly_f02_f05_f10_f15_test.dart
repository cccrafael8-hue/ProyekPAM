import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projectpam/features/catalog/catalog_page.dart';
import 'package:projectpam/features/invoice/invoice_page.dart';
import 'package:projectpam/features/payments/payment_verification_page.dart';
import 'package:projectpam/features/profile/address_pages.dart';

void main() {
  test('F05 CatalogItem parsing', () {
    final item = CatalogItem.fromJson({
      'id': 3,
      'name': 'Beras',
      'price': 65000,
      'stock': 0,
      'image_url': null,
      'category': {'id': 1, 'name': 'Sembako'},
      'rating_avg': 4.5,
      'rating_count': 12,
      'sold_count': 30,
    });
    expect(item.categoryName, 'Sembako');
    expect(item.stock, 0);
    expect(item.soldCount, 30);
  });

  test('F02 AddressModel parsing alamat utama', () {
    final a = AddressModel.fromJson({
      'id': 1,
      'label': 'Rumah',
      'recipient_name': 'Wesly',
      'phone': '0812',
      'address': 'Jl. Merdeka 1',
      'city': 'Medan',
      'district': 'Kota',
      'postal_code': '20111',
      'latitude': -6.2,
      'longitude': 106.8,
      'is_default': true,
    });
    expect(a.isDefault, isTrue);
    expect(a.latitude, -6.2);
  });

  test('F10 PaymentModel parsing + label status', () {
    final p = PaymentModel.fromJson({
      'id': 7,
      'status': 'pending',
      'amount': 100000,
      'bank_name': 'BCA',
      'order': {
        'order_number': 'ORD-1',
        'status': 'menunggu_verifikasi',
        'total': 100000,
        'user': {'name': 'Wesly', 'email': 'w@mail.id', 'phone': '0812'},
        'address_snapshot': 'Jl. Merdeka',
      },
    });
    expect(p.statusLabel, 'Menunggu Verifikasi');
    expect(p.customerName, 'Wesly');
    expect(p.orderNumber, 'ORD-1');
  });

  test('F15 InvoiceModel parsing dan PDF sungguhan', () async {
    final inv = InvoiceModel.fromJson({
      'invoice_number': 'INV/2026/001',
      'date': '2026-12-28',
      'order_number': 'ORD-1',
      'payment_status': 'approved',
      'customer': {'name': 'Wesly', 'email': 'w@mail.id', 'phone': '0812'},
      'address': 'Jl. Merdeka',
      'items': [
        {
          'product_name': 'Beras',
          'quantity': 2,
          'price': 65000,
          'subtotal': 130000,
        },
      ],
      'subtotal': 130000,
      'shipping_cost': 18000,
      'total': 148000,
    });
    expect(inv.items.single.quantity, 2);
    expect(inv.total, 148000);
    final bytes = await buildInvoicePdf(inv);
    expect(utf8.decode(bytes.take(4).toList()), '%PDF');
  });

  testWidgets('F10 chip status tampil', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: paymentStatusChip(
            const PaymentModel(id: 1, status: 'approved', amount: 1000),
          ),
        ),
      ),
    );
    expect(find.text('Disetujui'), findsOneWidget);
  });
}
