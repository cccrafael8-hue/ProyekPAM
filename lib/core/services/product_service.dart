
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/api_constants.dart';

class ProductService {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: ApiConstants.baseUrl,
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );

  // Mengambil daftar produk
  Future<List<dynamic>> getProducts() async {
    final response = await _dio.get('/v1/admin/products');

    return response.data['data'] as List<dynamic>;
  }

  // Mengambil daftar kategori
  Future<List<dynamic>> getCategories() async {
    final response = await _dio.get('/v1/admin/categories');

    return response.data['data'] as List<dynamic>;
  }

  // Menambahkan produk beserta gambar
  Future<Map<String, dynamic>> createProduct({
    required String name,
    required int categoryId,
    required double price,
    required int stock,
    required int weight,
    String? description,
    XFile? image,
  }) async {
    final formData = FormData.fromMap({
      'name': name,
      'category_id': categoryId,
      'price': price,
      'stock': stock,
      'weight': weight,
      'description': description ?? '',
      if (image != null)
        'image': MultipartFile.fromBytes(
          await image.readAsBytes(),
          filename: image.name,
        ),
    });

    final response = await _dio.post(
      '/v1/admin/products',
      data: formData,
    );

    return Map<String, dynamic>.from(response.data);
  }

  // Memperbarui produk
  Future<Map<String, dynamic>> updateProduct({
    required int productId,
    required Map<String, dynamic> data,
    XFile? image,
  }) async {
    final formData = FormData.fromMap({
      ...data,
      if (image != null)
        'image': MultipartFile.fromBytes(
          await image.readAsBytes(),
          filename: image.name,
        ),
      '_method': 'PUT',
    });

    final response = await _dio.post(
      '/v1/admin/products/$productId',
      data: formData,
    );

    return Map<String, dynamic>.from(response.data);
  }
}
