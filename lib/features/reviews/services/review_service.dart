import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_response.dart';
import '../models/review_model.dart';

/// Layanan ulasan & rating produk (F14).
///
/// Satu ulasan per item pesanan, hanya untuk pesanan berstatus Selesai;
/// aturan itu ditegakkan server (409 bila sudah diulas, 422 bila belum
/// selesai/validasi gagal) dan pesan server diteruskan ke UI.
class ReviewService {
  ReviewService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// Ulasan yang sudah ada untuk item pesanan ini, atau null bila belum ada.
  Future<ReviewModel?> getExistingReview(int orderItemId) async {
    final res = await _client
        .get(
          Uri.parse(
            '${ApiConstants.baseUrl}'
            '${ApiConstants.orderItemReview(orderItemId)}',
          ),
          headers: ApiResponse.headers(),
        )
        .timeout(const Duration(seconds: 20));

    final decoded = ApiResponse.decode(res.body);
    if (res.statusCode != 200) {
      throw ApiResponse.exception(
        res.statusCode,
        decoded,
        'Gagal memeriksa ulasan',
      );
    }
    final data = decoded?['data'];
    if (data is! Map) return null;
    return ReviewModel.fromJson(Map<String, dynamic>.from(data));
  }

  Future<ReviewModel> submitReview({
    required int orderItemId,
    required int rating,
    String? comment,
  }) async {
    final res = await _client
        .post(
          Uri.parse(
            '${ApiConstants.baseUrl}'
            '${ApiConstants.orderItemReview(orderItemId)}',
          ),
          headers: ApiResponse.headers(jsonBody: true),
          body: jsonEncode({
            'rating': rating,
            if (comment != null && comment.trim().isNotEmpty)
              'comment': comment.trim(),
          }),
        )
        .timeout(const Duration(seconds: 20));

    final decoded = ApiResponse.decode(res.body);
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw ApiResponse.exception(
        res.statusCode,
        decoded,
        'Gagal mengirim ulasan',
      );
    }
    final data = decoded?['data'];
    if (data is Map) {
      return ReviewModel.fromJson(Map<String, dynamic>.from(data));
    }
    // Respons sukses tanpa data ulasan: kembalikan representasi lokal.
    return ReviewModel(
      id: 0,
      rating: rating,
      comment: comment,
      orderItemId: orderItemId,
      createdAt: DateTime.now(),
    );
  }
}
