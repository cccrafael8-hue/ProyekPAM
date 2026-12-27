import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projectpam/features/auth/app_user.dart';
import 'package:projectpam/features/orders/models/admin_order_model.dart';
import 'package:projectpam/features/products/models/product_detail_model.dart';
import 'package:projectpam/features/reviews/models/review_model.dart';
import 'package:projectpam/features/reviews/pages/review_page.dart';
import 'package:projectpam/features/reviews/services/review_service.dart';

class _FakeReviewService extends ReviewService {
  @override
  Future<ReviewModel?> getExistingReview(int orderItemId) async => null;

  @override
  Future<ReviewModel> submitReview({
    required int orderItemId,
    required int rating,
    String? comment,
  }) async {
    return ReviewModel(id: 1, rating: rating, comment: comment);
  }
}

void main() {
  group('Parsing model F01/F06/F11', () {
    test('AppUser mengenali role admin dan customer', () {
      final admin = AppUser.fromJson({
        'id': 1,
        'name': 'Admin Toko',
        'email': 'admin@nusamart.id',
        'role': 'admin',
        'photo_url': null,
      });
      final customer = AppUser.fromJson({
        'id': '2',
        'name': 'Nadia Putri',
        'email': 'nadia.putri@email.com',
        'role': 'customer',
      });

      expect(admin.isAdmin, isTrue);
      expect(admin.roleLabel, 'Admin');
      expect(customer.isAdmin, isFalse);
      expect(customer.id, 2);
      expect(customer.toJson()['role'], 'customer');
    });

    test('ProductDetailModel mem-parse galeri, rating, dan ulasan', () {
      final product = ProductDetailModel.fromJson({
        'id': 10,
        'category_id': 3,
        'category_name': 'Minuman',
        'name': 'Matcha Uji Ceremonial Grade',
        'description': 'Matcha premium.',
        'price': '145000',
        'stock': 14,
        'weight_grams': 100,
        'image_url': 'https://example.com/utama.jpg',
        'images': [
          {
            'id': 2,
            'image_url': 'https://example.com/kedua.jpg',
            'is_primary': false,
            'sort_order': 2,
          },
          {
            'id': 1,
            'image_url': 'https://example.com/utama.jpg',
            'is_primary': true,
            'sort_order': 1,
          },
        ],
        'is_active': true,
        'rating_avg': 4.9,
        'rating_count': 128,
        'sold_count': 340,
        'reviews': [
          {
            'id': 7,
            'rating': 5,
            'comment': 'Rasa umami lembut.',
            'created_at': '2026-12-21T10:00:00.000Z',
            'user': {'id': 5, 'name': 'Raka Pratama'},
          },
        ],
      });

      expect(product.price, 145000);
      expect(product.galleryUrls.first, 'https://example.com/utama.jpg');
      expect(product.ratingAvg, 4.9);
      expect(product.reviews.single.userName, 'Raka Pratama');
      expect(product.isOutOfStock, isFalse);
    });

    test('AdminOrder mem-parse status, item, dan label status', () {
      final order = AdminOrder.fromJson({
        'id': 84,
        'order_number': 'ORD-20261221-0084',
        'status': 'diproses',
        'status_label': 'Diproses',
        'total': 385000,
        'subtotal': 367000,
        'shipping_cost': 18000,
        'courier': 'JNE Reguler',
        'tracking_number': null,
        'created_at': '2026-12-21T09:41:00.000Z',
        'user': {'id': 2, 'name': 'Nadia Putri', 'email': 'nadia@email.com'},
        'items_count': 3,
        'address_snapshot': {
          'full_address': 'Jl. Kemang Raya No. 24',
          'city': 'Jakarta Selatan',
        },
        'items': [
          {
            'id': 1,
            'product_id': 10,
            'product_name': 'Matcha Uji Ceremonial',
            'price': 145000,
            'quantity': 2,
            'subtotal': 290000,
          },
        ],
        'status_logs': [
          {
            'id': 1,
            'status': 'diproses',
            'note': 'Pembayaran disetujui',
            'created_at': '2026-12-21T10:00:00.000Z',
          },
        ],
      });

      expect(order.statusLabel, 'Diproses');
      expect(order.totalItems, 2);
      expect(order.addressSummary, contains('Kemang Raya'));
      expect(order.statusLogs.single.statusLabel, 'Diproses');
      expect(OrderStatus.label('menunggu_verifikasi'), 'Menunggu Verifikasi');
    });
  });

  testWidgets('ReviewPage: tombol Kirim nonaktif sebelum rating dipilih', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ReviewPage(
          orderItemId: 1,
          productName: 'Matcha Uji Ceremonial',
          orderNumber: 'ORD-0084',
          quantity: 2,
          price: 290000,
          service: _FakeReviewService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pilih rating bintang terlebih dahulu'), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Kirim Ulasan'),
    );
    expect(button.onPressed, isNull);

    await tester.tap(find.byTooltip('5 bintang'));
    await tester.pump();

    expect(find.text('5 dari 5 — Sangat Puas!'), findsOneWidget);
    final enabledButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Kirim Ulasan'),
    );
    expect(enabledButton.onPressed, isNotNull);
  });
}
