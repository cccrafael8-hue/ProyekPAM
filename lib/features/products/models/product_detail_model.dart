import '../../reviews/models/review_model.dart';

/// Satu gambar pada galeri detail produk (F06).
class ProductImageModel {
  const ProductImageModel({
    required this.id,
    required this.imageUrl,
    this.isPrimary = false,
    this.sortOrder = 0,
  });

  final int id;
  final String imageUrl;
  final bool isPrimary;
  final int sortOrder;

  factory ProductImageModel.fromJson(Map<String, dynamic> json) {
    return ProductImageModel(
      id: _toInt(json['id']),
      imageUrl:
          json['image_url']?.toString() ??
          json['url']?.toString() ??
          json['path']?.toString() ??
          '',
      isPrimary: json['is_primary'] == true || json['is_primary'] == 1,
      sortOrder: _toInt(json['sort_order']),
    );
  }
}

/// Detail produk untuk halaman F06, termasuk ringkasan rating dan ulasan
/// terbaru dari pesanan yang sudah selesai.
class ProductDetailModel {
  const ProductDetailModel({
    required this.id,
    this.categoryId,
    this.categoryName,
    required this.name,
    this.description,
    required this.price,
    required this.stock,
    required this.weightGrams,
    this.imageUrl,
    this.images = const [],
    this.isActive = true,
    this.ratingAvg = 0,
    this.ratingCount = 0,
    this.soldCount = 0,
    this.reviews = const [],
  });

  final int id;
  final int? categoryId;
  final String? categoryName;
  final String name;
  final String? description;
  final double price;
  final int stock;
  final int weightGrams;
  final String? imageUrl;
  final List<ProductImageModel> images;
  final bool isActive;
  final double ratingAvg;
  final int ratingCount;
  final int soldCount;
  final List<ReviewModel> reviews;

  bool get isOutOfStock => stock <= 0;

  /// URL gambar galeri; gambar utama didahulukan. Bila daftar gambar kosong,
  /// pakai [imageUrl] tunggal bila ada.
  List<String> get galleryUrls {
    final sorted = [...images]
      ..sort((a, b) {
        if (a.isPrimary != b.isPrimary) return a.isPrimary ? -1 : 1;
        return a.sortOrder.compareTo(b.sortOrder);
      });
    final urls = sorted
        .map((e) => e.imageUrl)
        .where((url) => url.trim().isNotEmpty)
        .toList();
    if (urls.isEmpty && imageUrl != null && imageUrl!.trim().isNotEmpty) {
      urls.add(imageUrl!.trim());
    }
    return urls;
  }

  factory ProductDetailModel.fromJson(Map<String, dynamic> json) {
    final category = json['category'];
    final rawImages = json['images'];
    final rawReviews = json['reviews'];
    return ProductDetailModel(
      id: _toInt(json['id']),
      categoryId: _toIntOrNull(json['category_id']),
      categoryName:
          json['category_name']?.toString() ??
          (category is Map ? category['name']?.toString() : null),
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      price: _toDouble(json['price']),
      stock: _toInt(json['stock']),
      weightGrams: _toInt(json['weight_grams'] ?? json['weight']),
      imageUrl: json['image_url']?.toString(),
      images: rawImages is List
          ? rawImages
                .whereType<Map>()
                .map(
                  (e) =>
                      ProductImageModel.fromJson(Map<String, dynamic>.from(e)),
                )
                .toList()
          : const [],
      isActive:
          json['is_active'] == null ||
          json['is_active'] == true ||
          json['is_active'] == 1,
      ratingAvg: _toDouble(json['rating_avg']),
      ratingCount: _toInt(json['rating_count']),
      soldCount: _toInt(json['sold_count']),
      reviews: rawReviews is List
          ? rawReviews
                .whereType<Map>()
                .map((e) => ReviewModel.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : const [],
    );
  }
}

int _toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

int? _toIntOrNull(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString());
}

double _toDouble(dynamic value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}
