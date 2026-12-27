import 'package:http/http.dart' as http;

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_response.dart';
import '../../reviews/models/review_model.dart';
import '../models/product_detail_model.dart';

/// Mengambil detail produk (F06) dan daftar ulasannya dari REST API.
class ProductDetailService {
  ProductDetailService({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  Future<ProductDetailModel> getProductDetail(int productId) async {
    final res = await _client
        .get(
          Uri.parse(
            '${ApiConstants.baseUrl}${ApiConstants.productDetail(productId)}',
          ),
          headers: ApiResponse.headers(),
        )
        .timeout(const Duration(seconds: 20));

    final decoded = ApiResponse.decode(res.body);
    if (res.statusCode != 200) {
      throw ApiResponse.exception(
        res.statusCode,
        decoded,
        'Gagal memuat detail produk',
      );
    }
    final data = decoded?['data'];
    if (data is! Map) {
      throw Exception('Data detail produk tidak ditemukan.');
    }
    return ProductDetailModel.fromJson(Map<String, dynamic>.from(data));
  }

  Future<List<ReviewModel>> getProductReviews(int productId) async {
    final res = await _client
        .get(
          Uri.parse(
            '${ApiConstants.baseUrl}${ApiConstants.productReviews(productId)}',
          ),
          headers: ApiResponse.headers(),
        )
        .timeout(const Duration(seconds: 20));

    final decoded = ApiResponse.decode(res.body);
    if (res.statusCode != 200) {
      throw ApiResponse.exception(
        res.statusCode,
        decoded,
        'Gagal memuat ulasan produk',
      );
    }
    final data = decoded?['data'];
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((e) => ReviewModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }
}
