class CategoryOption {
  const CategoryOption({required this.id, required this.name});

  final int id;
  final String name;

  factory CategoryOption.fromJson(Map<String, dynamic> json) {
    return CategoryOption(
      id: _toInt(json['id']),
      name: json['name']?.toString() ?? '-',
    );
  }
}

class ProductModel {
  const ProductModel({
    required this.id,
    this.categoryId,
    this.categoryName,
    required this.name,
    this.description,
    required this.price,
    required this.stock,
    required this.weight,
    this.imageUrl,
    required this.isActive,
    required this.hasOrders,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final int? categoryId;
  final String? categoryName;
  final String name;
  final String? description;
  final double price;
  final int stock;
  final int weight;
  final String? imageUrl;
  final bool isActive;
  final bool hasOrders;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Stok dianggap menipis jika > 0 dan <= 5.
  bool get isLowStock => stock > 0 && stock <= 5;

  /// Stok habis jika <= 0.
  bool get isOutOfStock => stock <= 0;

  ProductModel copyWith({
    int? id,
    int? categoryId,
    String? categoryName,
    String? name,
    String? description,
    double? price,
    int? stock,
    int? weight,
    String? imageUrl,
    bool? isActive,
    bool? hasOrders,
  }) {
    return ProductModel(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      stock: stock ?? this.stock,
      weight: weight ?? this.weight,
      imageUrl: imageUrl ?? this.imageUrl,
      isActive: isActive ?? this.isActive,
      hasOrders: hasOrders ?? this.hasOrders,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final categoryJson = json['category'];
    return ProductModel(
      id: _toInt(json['id']),
      categoryId: json['category_id'] == null
          ? null
          : _toInt(json['category_id']),
      categoryName:
          json['category_name']?.toString() ??
          (categoryJson is Map<String, dynamic>
              ? categoryJson['name']?.toString()
              : null),
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      price: _toDouble(json['price']),
      stock: _toInt(json['stock']),
      weight: _toInt(json['weight_grams'] ?? json['weight']),
      imageUrl: json['image_url']?.toString() ?? _firstImageUrl(json['images']),
      isActive: json['is_active'] == true || json['is_active'] == 1,
      hasOrders:
          json['has_orders'] == true || _toInt(json['order_items_count']) > 0,
      createdAt: _toDate(json['created_at']),
      updatedAt: _toDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toPayload() {
    return {
      'category_id': categoryId,
      'name': name.trim(),
      'description': description?.trim(),
      'price': price,
      'stock': stock,
      'weight_grams': weight,
      'image_url': imageUrl?.trim().isEmpty == true ? null : imageUrl?.trim(),
      'is_active': isActive,
    };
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

DateTime? _toDate(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString());
}

String? _firstImageUrl(dynamic images) {
  if (images is List && images.isNotEmpty) {
    final first = images.first;
    if (first is Map<String, dynamic>) {
      return first['url']?.toString() ?? first['path']?.toString();
    }
  }
  return null;
}
