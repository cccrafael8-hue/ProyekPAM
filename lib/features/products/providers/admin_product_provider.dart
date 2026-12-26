import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/network/api_exception.dart';
import '../models/product_model.dart';
import '../services/admin_product_service.dart';

class AdminProductProvider extends ChangeNotifier {
  AdminProductProvider({AdminProductService? service})
    : _service = service ?? AdminProductService();

  final AdminProductService _service;

  List<ProductModel> _products = [];
  List<CategoryOption> _categories = [];

  bool _isLoading = false;
  bool _isSubmitting = false;
  bool _isPreviewMode = false;

  String? _errorMessage;
  String _searchQuery = '';

  // GETTERS
  List<ProductModel> get products => _products;
  List<CategoryOption> get categories => _categories;

  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  bool get isPreviewMode => _isPreviewMode;

  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;

  // FILTER PRODUK
  List<ProductModel> get filteredProducts {
    if (_searchQuery.trim().isEmpty) {
      return _products;
    }

    final query = _searchQuery.trim().toLowerCase();

    return _products.where((product) {
      return product.name.toLowerCase().contains(query) ||
          (product.categoryName?.toLowerCase().contains(query) ?? false);
    }).toList();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  // MEMUAT PRODUK DAN KATEGORI DARI LARAVEL
  Future<void> loadAll() async {
    _isLoading = true;
    _errorMessage = null;
    _isPreviewMode = false;

    notifyListeners();

    try {
      final results = await Future.wait([
        _service.fetchProducts(),
        _service.fetchCategories(),
      ]);

      _products = results[0] as List<ProductModel>;
      _categories = results[1] as List<CategoryOption>;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = 'Gagal memuat data produk: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // MODE PREVIEW
  void loadPreviewData() {
    _isPreviewMode = true;
    _errorMessage = null;
    _isLoading = false;

    _categories = const [
      CategoryOption(id: 1, name: 'Minuman'),
      CategoryOption(id: 2, name: 'Alat Seduh'),
      CategoryOption(id: 3, name: 'Camilan'),
    ];

    _products = const [
      ProductModel(
        id: 1,
        categoryId: 1,
        categoryName: 'Minuman',
        name: 'Kopi Gayo Arabica 250g',
        description:
            'Biji kopi arabika segar langsung dari dataran tinggi Gayo.',
        price: 92000,
        stock: 1,
        weight: 250,
        isActive: true,
        hasOrders: true,
      ),
      ProductModel(
        id: 2,
        categoryId: 2,
        categoryName: 'Alat Seduh',
        name: 'Tumbler Termos 500ml',
        description: 'Botol termos stainless steel menjaga suhu panas/dingin.',
        price: 189000,
        stock: 0,
        weight: 350,
        isActive: true,
        hasOrders: true,
      ),
      ProductModel(
        id: 3,
        categoryId: 1,
        categoryName: 'Minuman',
        name: 'Matcha Uji Ceremonial',
        description: 'Bubuk matcha premium grade seremonial asal Uji, Jepang.',
        price: 145000,
        stock: 14,
        weight: 100,
        isActive: true,
        hasOrders: true,
      ),
      ProductModel(
        id: 4,
        categoryId: 2,
        categoryName: 'Alat Seduh',
        name: 'V60 Ceramic Dripper',
        description: 'Alat seduh kopi manual berbahan keramik tahan panas.',
        price: 115000,
        stock: 8,
        weight: 400,
        isActive: true,
        hasOrders: false,
      ),
    ];

    notifyListeners();
  }

  // TAMBAH PRODUK
  Future<String?> createProduct(
    ProductModel product, {
    List<XFile> images = const [],
  }) async {
    if (_isSubmitting) return 'Sedang memproses permintaan.';

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (_isPreviewMode) {
        final nextId = _products.isEmpty
            ? 1
            : _products.map((item) => item.id).reduce((a, b) => a > b ? a : b) +
                  1;

        final created = ProductModel(
          id: nextId,
          categoryId: product.categoryId,
          categoryName: _findCategoryName(product.categoryId),
          name: product.name,
          description: product.description,
          price: product.price,
          stock: product.stock,
          weight: product.weight,
          imageUrl: product.imageUrl,
          isActive: product.isActive,
          hasOrders: false,
        );

        _products.insert(0, created);
        return null;
      }

      final created = await _service.createProduct(product, images: images);

      // Tambahkan produk hasil respons Laravel.
      _products.insert(0, created);

      return null;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return e.message;
    } catch (e) {
      _errorMessage = 'Gagal menambahkan produk: $e';
      return _errorMessage;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  // EDIT PRODUK
  Future<String?> updateProduct(
    ProductModel product, {
    List<XFile> images = const [],
  }) async {
    if (_isSubmitting) return 'Sedang memproses permintaan.';

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (_isPreviewMode) {
        final updated = ProductModel(
          id: product.id,
          categoryId: product.categoryId,
          categoryName: _findCategoryName(product.categoryId),
          name: product.name,
          description: product.description,
          price: product.price,
          stock: product.stock,
          weight: product.weight,
          imageUrl: product.imageUrl,
          isActive: product.isActive,
          hasOrders: product.hasOrders,
        );

        _products = _products
            .map((item) => item.id == updated.id ? updated : item)
            .toList();

        return null;
      }

      final updated = await _service.updateProduct(product, images: images);

      // Ganti data lama dengan respons terbaru dari Laravel.
      _products = _products
          .map((item) => item.id == updated.id ? updated : item)
          .toList();

      return null;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return e.message;
    } catch (e) {
      _errorMessage = 'Gagal memperbarui produk: $e';
      return _errorMessage;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  // NONAKTIFKAN PRODUK
  Future<String?> deactivateProduct(ProductModel product) async {
    if (_isSubmitting) return 'Sedang memproses permintaan.';

    _isSubmitting = true;
    notifyListeners();

    try {
      if (_isPreviewMode) {
        _products = _products.map((item) {
          return item.id == product.id ? item.copyWith(isActive: false) : item;
        }).toList();

        return null;
      }

      final updated = await _service.deactivateProduct(product.id);

      _products = _products.map((item) {
        return item.id == updated.id ? updated : item;
      }).toList();

      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Gagal menonaktifkan produk: $e';
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  // AKTIFKAN PRODUK
  Future<String?> activateProduct(ProductModel product) async {
    if (_isSubmitting) return 'Sedang memproses permintaan.';

    _isSubmitting = true;
    notifyListeners();

    try {
      if (_isPreviewMode) {
        _products = _products.map((item) {
          return item.id == product.id ? item.copyWith(isActive: true) : item;
        }).toList();

        return null;
      }

      final updated = await _service.toggleStatus(product.id, isActive: true);

      _products = _products.map((item) {
        return item.id == updated.id ? updated : item;
      }).toList();

      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Gagal mengaktifkan produk: $e';
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  // HAPUS PRODUK
  Future<String?> deleteProduct(ProductModel product) async {
    if (_isSubmitting) return 'Sedang memproses permintaan.';

    _isSubmitting = true;
    notifyListeners();

    try {
      if (_isPreviewMode) {
        _products = _products.where((item) => item.id != product.id).toList();

        return null;
      }

      final result = await _service.deleteOrDeactivateProduct(product.id);

      final action = result['action']?.toString();

      if (action == 'deactivated' && result['data'] is Map<String, dynamic>) {
        final updated = ProductModel.fromJson(
          result['data'] as Map<String, dynamic>,
        );

        _products = _products.map((item) {
          return item.id == updated.id ? updated : item;
        }).toList();
      } else {
        _products = _products.where((item) => item.id != product.id).toList();
      }

      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Gagal menghapus produk: $e';
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  // MENCARI NAMA KATEGORI
  String? _findCategoryName(int? categoryId) {
    if (categoryId == null) return null;

    for (final category in _categories) {
      if (category.id == categoryId) {
        return category.name;
      }
    }

    return null;
  }
}
