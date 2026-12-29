import 'package:flutter/foundation.dart';

import '../../checkout/models/checkout_model.dart';
import '../../products/models/catalog_product_model.dart';

class CartItemModel {
  const CartItemModel({
    required this.productId,
    required this.productName,
    required this.price,
    required this.stock,
    required this.weightGrams,
    required this.qty,
    this.imageUrl,
  });

  final int productId;
  final String productName;
  final double price;
  final int stock;
  final int weightGrams;
  final int qty;
  final String? imageUrl;

  double get subtotal => price * qty;
  bool get isAtMaxStock => qty >= stock;

  CartItemModel copyWith({int? qty}) {
    return CartItemModel(
      productId: productId,
      productName: productName,
      price: price,
      stock: stock,
      weightGrams: weightGrams,
      qty: qty ?? this.qty,
      imageUrl: imageUrl,
    );
  }

  CheckoutCartItemInput toCheckoutInput() {
    return CheckoutCartItemInput(
      productId: productId,
      productName: productName,
      qty: qty,
      clientPrice: price,
      weightGrams: weightGrams,
    );
  }
}

/// State keranjang belanja sementara (in-memory) yang siap dihubungkan
/// ke SQLite dan langsung mengirim daftar item ke `CheckoutPage` (F08).
class CartProvider extends ChangeNotifier {
  CartProvider._();
  static final CartProvider instance = CartProvider._();

  final List<CartItemModel> _items = [];

  String? _lastAddedMessage;

  List<CartItemModel> get items => List.unmodifiable(_items);
  int get itemCount => _items.length;
  int get totalQty => _items.fold(0, (sum, e) => sum + e.qty);
  double get subtotal => _items.fold(0, (sum, e) => sum + e.subtotal);
  String? get lastAddedMessage => _lastAddedMessage;

  List<CheckoutCartItemInput> toCheckoutItems() =>
      _items.map((e) => e.toCheckoutInput()).toList();

  void clearLastMessage() {
    if (_lastAddedMessage != null) {
      _lastAddedMessage = null;
      notifyListeners();
    }
  }

  /// Menambahkan produk ke keranjang dengan batas maksimal sesuai stok.
  void addProduct(CatalogProductModel product, {int qty = 1}) {
    if (product.stock <= 0) return;

    final idx = _items.indexWhere((e) => e.productId == product.id);
    if (idx >= 0) {
      final existing = _items[idx];
      final nextQty = (existing.qty + qty).clamp(1, product.stock);
      _items[idx] = existing.copyWith(qty: nextQty);
    } else {
      final clampedQty = qty.clamp(1, product.stock);
      _items.add(
        CartItemModel(
          productId: product.id,
          productName: product.name,
          price: product.price,
          stock: product.stock,
          weightGrams: product.weightGrams,
          qty: clampedQty,
          imageUrl: product.imageUrl,
        ),
      );
    }

    _lastAddedMessage = 'Berhasil ditambahkan ke keranjang';
    notifyListeners();
  }

  void updateQty(int productId, int newQty) {
    final idx = _items.indexWhere((e) => e.productId == productId);
    if (idx < 0) return;

    final item = _items[idx];
    final clamped = newQty.clamp(1, item.stock > 0 ? item.stock : 1);
    _items[idx] = item.copyWith(qty: clamped);
    notifyListeners();
  }

  void removeItem(int productId) {
    _items.removeWhere((e) => e.productId == productId);
    notifyListeners();
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }
}

