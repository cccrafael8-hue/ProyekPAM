/// Ulasan & rating produk (F14), juga ditampilkan di detail produk (F06).
class ReviewModel {
  const ReviewModel({
    required this.id,
    required this.rating,
    this.comment,
    this.createdAt,
    this.userId,
    this.userName,
    this.orderItemId,
    this.productId,
  });

  final int id;

  /// Rating bilangan bulat 1-5.
  final int rating;
  final String? comment;
  final DateTime? createdAt;
  final int? userId;
  final String? userName;
  final int? orderItemId;
  final int? productId;

  factory ReviewModel.fromJson(Map<String, dynamic> json) {
    final user = json['user'];
    return ReviewModel(
      id: _toInt(json['id']),
      rating: _toInt(json['rating']).clamp(0, 5),
      comment: json['comment']?.toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      userId: user is Map
          ? _toIntOrNull(user['id'])
          : _toIntOrNull(json['user_id']),
      userName: user is Map
          ? user['name']?.toString()
          : json['user_name']?.toString(),
      orderItemId: _toIntOrNull(json['order_item_id']),
      productId: _toIntOrNull(json['product_id']),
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
