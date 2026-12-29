import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../models/catalog_product_model.dart';
import '../services/catalog_service.dart';

enum CatalogSortOption {
  latest('latest', 'Terbaru'),
  cheapest('cheapest', 'Termurah'),
  bestSelling('best_selling', 'Terlaris');

  const CatalogSortOption(this.apiValue, this.label);
  final String apiValue;
  final String label;
}

class CatalogProvider extends ChangeNotifier {
  CatalogProvider({CatalogService? service})
      : _service = service ?? CatalogService();

  final CatalogService _service;

  List<CatalogCategoryModel> _categories = [];
  List<CatalogProductModel> _allPreviewProducts = [];
  List<CatalogProductModel> _products = [];

  String _searchQuery = '';
  int? _selectedCategoryId;
  CatalogSortOption _sortOption = CatalogSortOption.latest;
  double? _minPrice;
  double? _maxPrice;

  bool _isLoading = false;
  bool _isPreviewMode = false;
  String? _errorMessage;

  List<CatalogCategoryModel> get categories => _categories;
  List<CatalogProductModel> get products => _products;
  String get searchQuery => _searchQuery;
  int? get selectedCategoryId => _selectedCategoryId;
  CatalogSortOption get sortOption => _sortOption;
  double? get minPrice => _minPrice;
  double? get maxPrice => _maxPrice;
  bool get isLoading => _isLoading;
  bool get isPreviewMode => _isPreviewMode;
  String? get errorMessage => _errorMessage;

  bool get hasActiveFilter =>
      _searchQuery.trim().isNotEmpty ||
      _selectedCategoryId != null ||
      _minPrice != null ||
      _maxPrice != null ||
      _sortOption != CatalogSortOption.latest;

  Future<void> loadAll() async {
    _isLoading = true;
    _errorMessage = null;
    _isPreviewMode = false;
    notifyListeners();

    try {
      final results = await Future.wait([
        _service.fetchCategories(),
        _service.fetchProducts(
          search: _searchQuery,
          categoryId: _selectedCategoryId,
          sort: _sortOption.apiValue,
          minPrice: _minPrice,
          maxPrice: _maxPrice,
        ),
      ]);
      _categories = results[0] as List<CatalogCategoryModel>;
      _products = results[1] as List<CatalogProductModel>;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Gagal memuat katalog produk.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Data preview identik dengan desain F05 NusaMart.
  void loadPreviewData() {
    _isPreviewMode = true;
    _isLoading = false;
    _errorMessage = null;
    _categories = const [
      CatalogCategoryModel(id: 1, name: 'Minuman'),
      CatalogCategoryModel(id: 2, name: 'Alat Seduh'),
      CatalogCategoryModel(id: 3, name: 'Camilan'),
    ];
    _allPreviewProducts = const [
      CatalogProductModel(
        id: 3,
        categoryId: 1,
        categoryName: 'Minuman',
        name: 'Matcha Uji Ceremonial',
        description:
            'Bubuk matcha ceremonial grade langsung dari Uji, Jepang. Rasa umami lembut, tidak pahit, cocok untuk latte atau seduhan tradisional.',
        price: 145000,
        stock: 14,
        weightGrams: 100,
        soldCount: 340,
        ratingAvg: 4.9,
        ratingCount: 128,
        latestReview: CatalogReviewPreview(
          reviewerName: 'Raka Pratama',
          rating: 5,
          comment: 'Rasa umami lembut, tidak pahit, kemasan aman.',
        ),
      ),
      CatalogProductModel(
        id: 2,
        categoryId: 2,
        categoryName: 'Alat Seduh',
        name: 'Tumbler Termos 500ml',
        description:
            'Botol termos stainless steel double wall menjaga minuman tetap panas/dingin hingga 12 jam.',
        price: 189000,
        stock: 0,
        weightGrams: 350,
        soldCount: 210,
        ratingAvg: 4.8,
        ratingCount: 84,
      ),
      CatalogProductModel(
        id: 1,
        categoryId: 1,
        categoryName: 'Minuman',
        name: 'Kopi Gayo Arabica 250g',
        description:
            'Biji kopi arabika segar langsung dari roastery dataran tinggi Gayo dengan notes cokelat dan karamel.',
        price: 92000,
        stock: 1,
        weightGrams: 250,
        soldCount: 520,
        ratingAvg: 4.9,
        ratingCount: 215,
        latestReview: CatalogReviewPreview(
          reviewerName: 'Dina Larasati',
          rating: 5,
          comment: 'Aroma wangi banget, freshly roasted!',
        ),
      ),
      CatalogProductModel(
        id: 4,
        categoryId: 2,
        categoryName: 'Alat Seduh',
        name: 'V60 Ceramic Dripper',
        description:
            'Alat seduh kopi pour-over berbahan keramik tahan panas untuk ekstraksi yang lebih merata.',
        price: 115000,
        stock: 8,
        weightGrams: 400,
        soldCount: 95,
        ratingAvg: 4.7,
        ratingCount: 42,
      ),
    ];
    _applyPreviewFilters();
    notifyListeners();
  }

  Future<void> setSearchQuery(String query) async {
    _searchQuery = query;
    if (_isPreviewMode) {
      _applyPreviewFilters();
      notifyListeners();
    } else {
      await _refreshProducts();
    }
  }

  Future<void> selectCategory(int? categoryId) async {
    _selectedCategoryId = categoryId;
    if (_isPreviewMode) {
      _applyPreviewFilters();
      notifyListeners();
    } else {
      await _refreshProducts();
    }
  }

  Future<void> applyFilters({
    required CatalogSortOption sort,
    double? minPrice,
    double? maxPrice,
  }) async {
    _sortOption = sort;
    _minPrice = minPrice;
    _maxPrice = maxPrice;
    if (_isPreviewMode) {
      _applyPreviewFilters();
      notifyListeners();
    } else {
      await _refreshProducts();
    }
  }

  Future<void> resetFilters() async {
    _searchQuery = '';
    _selectedCategoryId = null;
    _sortOption = CatalogSortOption.latest;
    _minPrice = null;
    _maxPrice = null;
    if (_isPreviewMode) {
      _applyPreviewFilters();
      notifyListeners();
    } else {
      await _refreshProducts();
    }
  }

  Future<void> _refreshProducts() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _products = await _service.fetchProducts(
        search: _searchQuery,
        categoryId: _selectedCategoryId,
        sort: _sortOption.apiValue,
        minPrice: _minPrice,
        maxPrice: _maxPrice,
      );
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Gagal memuat produk.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _applyPreviewFilters() {
    var list = List<CatalogProductModel>.from(_allPreviewProducts);

    final q = _searchQuery.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list
          .where((p) =>
              p.name.toLowerCase().contains(q) ||
              (p.categoryName?.toLowerCase().contains(q) ?? false))
          .toList();
    }

    if (_selectedCategoryId != null) {
      list = list.where((p) => p.categoryId == _selectedCategoryId).toList();
    }

    if (_minPrice != null) {
      list = list.where((p) => p.price >= _minPrice!).toList();
    }

    if (_maxPrice != null) {
      list = list.where((p) => p.price <= _maxPrice!).toList();
    }

    switch (_sortOption) {
      case CatalogSortOption.latest:
        break;
      case CatalogSortOption.cheapest:
        list.sort((a, b) => a.price.compareTo(b.price));
      case CatalogSortOption.bestSelling:
        list.sort((a, b) => b.soldCount.compareTo(a.soldCount));
    }

    _products = list;
  }
}

