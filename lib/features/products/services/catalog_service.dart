import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../models/catalog_product_model.dart';

class CatalogService {
  CatalogService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<List<CatalogCategoryModel>> fetchCategories() async {
    final response = await _client.get(ApiConstants.publicCategories);
    final list = _extractList(response['data']);
    return list
        .whereType<Map<String, dynamic>>()
        .map(CatalogCategoryModel.fromJson)
        .toList();
  }

  Future<List<CatalogProductModel>> fetchProducts({
    String? search,
    int? categoryId,
    String sort = 'latest',
    double? minPrice,
    double? maxPrice,
    int page = 1,
  }) async {
    final query = <String, String>{
      'sort': sort,
      'page': page.toString(),
    };
    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }
    if (categoryId != null) {
      query['category_id'] = categoryId.toString();
    }
    if (minPrice != null) {
      query['min_price'] = minPrice.round().toString();
    }
    if (maxPrice != null) {
      query['max_price'] = maxPrice.round().toString();
    }

    final response = await _client.get(
      ApiConstants.publicProducts,
      queryParameters: query,
    );
    final list = _extractList(response['data']);
    return list
        .whereType<Map<String, dynamic>>()
        .map(CatalogProductModel.fromJson)
        .toList();
  }

  Future<CatalogProductModel> fetchProductDetail(int id) async {
    final response = await _client.get(ApiConstants.publicProductDetail(id));
    return CatalogProductModel.fromJson(
      response['data'] as Map<String, dynamic>,
    );
  }

  List<dynamic> _extractList(dynamic data) {
    if (data is List<dynamic>) return data;
    if (data is Map<String, dynamic> && data['data'] is List<dynamic>) {
      return data['data'] as List<dynamic>;
    }
    return const [];
  }
}

