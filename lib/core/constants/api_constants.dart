class ApiConstants {
  ApiConstants._();

  /// Ganti sesuai lokasi server Laravel Anda:
  /// - Android Emulator: http://10.0.2.2:8000/api/v1
  /// - iOS Simulator / Desktop / Web: http://127.0.0.1:8000/api/v1
  /// - HP Fisik (Wi-Fi sama): http://<IP-LAN-PC>:8000/api/v1
  static const String baseUrl = 'http://10.0.2.2:8000/api/v1';

  // Admin - Kelola Produk (F04)
  static const String adminProducts = '/admin/products';
  static String adminProductDetail(int id) => '/admin/products/$id';
  static String adminProductDeactivate(int id) =>
      '/admin/products/$id/deactivate';
  static String adminProductToggleStatus(int id) =>
      '/admin/products/$id/toggle-status';

  // Categories (dropdown form produk)
  static const String adminCategories = '/admin/categories';
}

