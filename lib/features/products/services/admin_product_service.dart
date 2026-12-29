import 'package:image_picker/image_picker.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../auth/auth_service.dart';
import '../models/product_model.dart';

class AdminProductService {
  AdminProductService({ApiClient? client})
      : _client = client ??
            ApiClient(tokenProvider: AuthService().getApiToken);

  final ApiClient _client;

  Future<List<ProductModel>> fetchProducts({
    String? search,
    String? stockStatus,
  }) async {
    final query = <String, String>{};

    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }

    if (stockStatus != null && stockStatus.isNotEmpty) {
      query['stock_status'] = stockStatus;
    }

    final response = await _client.get(
      ApiConstants.adminProducts,
      queryParameters: query.isEmpty ? null : query,
    );

    final rawList = _extractList(response['data']);

    return rawList
        .whereType<Map<String, dynamic>>()
        .map(ProductModel.fromJson)
        .toList();
  }

  Future<List<CategoryOption>> fetchCategories() async {
    final response = await _client.get(ApiConstants.adminCategories);
    final rawList = _extractList(response['data']);

    return rawList
        .whereType<Map<String, dynamic>>()
        .map(CategoryOption.fromJson)
        .toList();
  }

  /// Tambah produk dengan gambar opsional.

  Future<ProductModel> createProduct(
    ProductModel product, {
    List<XFile> images = const [],
  }) async {
    final response = await _client.postMultipart(
      ApiConstants.adminProducts,
      fields: _productFields(product),
      files: await _prepareImages(images),
    );

    return ProductModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<ProductModel> updateProduct(
    ProductModel product, {
    List<XFile> images = const [],
  }) async {
    final fields = _productFields(product);
    fields['_method'] = 'PUT';

    final response = await _client.postMultipart(
      ApiConstants.adminProductDetail(product.id),
      fields: fields,
      files: await _prepareImages(images),
    );

    return ProductModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<List<MultipartFileData>> _prepareImages(List<XFile> images) async {
    final files = <MultipartFileData>[];

    for (var i = 0; i < images.length; i++) {
      files.add(
        MultipartFileData(
          bytes: await images[i].readAsBytes(),
          fileName: images[i].name,
          fieldName: 'images[$i]',
        ),
      );
    }

    return files;
  }

  Map<String, dynamic> _productFields(ProductModel product) {
    final fields = product.toPayload();
    fields.remove('image_url');
    return fields;
  }

  Future<ProductModel> deactivateProduct(int id) async {
    final response = await _client.patch(
      ApiConstants.adminProductDeactivate(id),
    );

    return ProductModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<ProductModel> toggleStatus(int id, {required bool isActive}) async {
    final response = await _client.patch(
      ApiConstants.adminProductToggleStatus(id),
      body: {'is_active': isActive},
    );

    return ProductModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> deleteOrDeactivateProduct(int id) async {
    return _client.delete(ApiConstants.adminProductDetail(id));
  }

  List<dynamic> _extractList(dynamic data) {
    if (data is List<dynamic>) return data;

    if (data is Map<String, dynamic> && data['data'] is List<dynamic>) {
      return data['data'] as List<dynamic>;
    }

    return const [];
  }
}
