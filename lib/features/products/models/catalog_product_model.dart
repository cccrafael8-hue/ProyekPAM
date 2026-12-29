class CatalogCategoryModel {
  const CatalogCategoryModel({
    required this.id,
    required this.name,
  });

  final int id;
  final String name;

  factory CatalogCategoryModel.fromJson(Map<String, dynamic> json) {
    return CatalogCategoryModel(
      id: _toInt(json['id']),
      name: json['name']?.toString() ?? '-',
    );
  }
}

class CatalogReviewPreview {
  const CatalogReviewPreview({
    required this.reviewerName,
    required this.rating,
    required this.comment,
  });

  final String reviewerName;
  final int rating;
  final String comment;

  factory CatalogReviewPreview.fromJson(Map<String, dynamic> json) {
    final user = json['user'];
    return CatalogReviewPreview(
      reviewerName: json['reviewer_name']?.toString() ??
          (user is Map<String, dynamic> ? user['name']?.toString() : null) ??
          'Pembeli',
      rating: _toInt(json['rating']),
      comment: json['comment']?.toString() ?? '',
    );
  }
}

class CatalogProductModel {
  const CatalogProductModel({
    required this.id,
    this.categoryId,
    this.categoryName,
    required this.name,
    this.description,
    required this.price,
    required this.stock,
    required this.weightGrams,
    this.soldCount = 0,
    this.ratingAvg = 0,
    this.ratingCount = 0,
    this.imageUrl,
    this.images = const [],
    this.latestReview,
  });

  final int id;
  final int? categoryId;
  final String? categoryName;
  final String name;
  final String? description;
  final double price;
  final int stock;
  final int weightGrams;
  final int soldCount;
  final double ratingAvg;
  final int ratingCount;
  final String? imageUrl;
  final List<String> images;
  final CatalogReviewPreview? latestReview;

  bool get isOutOfStock => stock <= 0;

  factory CatalogProductModel.fromJson(Map<String, dynamic> json) {
    final categoryJson = json['category'];
    final rawImages = json['images'];
    final parsedImages = <String>[];
    if (rawImages is List) {
      for (final img in rawImages) {
        if (img is String && img.isNotEmpty) {
          parsedImages.add(img);
        } else if (img is Map<String, dynamic>) {
          final url = img['url']?.toString() ?? img['path']?.toString();
          if (url != null && url.isNotEmpty) parsedImages.add(url);
        }
      }
    }

    final primaryUrl = json['image_url']?.toString() ??
        (parsedImages.isNotEmpty ? parsedImages.first : null);

    final reviewJson = json['latest_review'];

    return CatalogProductModel(
      id: _toInt(json['id']),
      categoryId:
          json['category_id'] == null ? null : _toInt(json['category_id']),
      categoryName: json['category_name']?.toString() ??
          (categoryJson is Map<String, dynamic>
              ? categoryJson['name']?.toString()
              : null),
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      price: _toDouble(json['price']),
      stock: _toInt(json['stock']),
      weightGrams: _toInt(json['weight_grams'] ?? json['weight']),
      soldCount: _toInt(json['sold_count']),
      ratingAvg: _toDouble(json['rating_avg']),
      ratingCount: _toInt(json['rating_count']),
      imageUrl: primaryUrl,
      images: parsedImages.isNotEmpty
          ? parsedImages
          : (primaryUrl != null ? [primaryUrl] : const []),
      latestReview: reviewJson is Map<String, dynamic>
          ? CatalogReviewPreview.fromJson(reviewJson)
          : null,
    );
  }
}

int _toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

double _toDouble(dynamic value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

