class ApiConstants {
  ApiConstants._();

  /// Ganti sesuai lokasi server Laravel Anda:
  /// - Android Emulator: http://10.0.2.2:8000/api/v1
  /// - iOS Simulator / Desktop / Web: http://127.0.0.1:8000/api/v1
  /// - HP Fisik (Wi-Fi sama): http://<IP-LAN-PC>:8000/api/v1
  static const String baseUrl = 'http://10.0.2.2:8000/api/v1';

  /// Endpoint di luar prefix `/v1` (mis. `POST /api/auth/firebase`).
  static String get apiRootUrl => baseUrl.endsWith('/v1')
      ? baseUrl.substring(0, baseUrl.length - 3)
      : baseUrl;
  static const String authFirebase = '/auth/firebase';

  // Admin - Kelola Produk (F04)
  static const String adminProducts = '/admin/products';
  static String adminProductDetail(int id) => '/admin/products/$id';
  static String adminProductDeactivate(int id) =>
      '/admin/products/$id/deactivate';
  static String adminProductToggleStatus(int id) =>
      '/admin/products/$id/toggle-status';

  // Categories (dropdown form produk)
  static const String adminCategories = '/admin/categories';

  /// Base URL tanpa segmen `/v1`, untuk endpoint auth di `/api/auth/...`.
  static String get authBaseUrl => baseUrl.replaceFirst('/api/v1', '/api');

  // F01 - Registrasi & Login
  static const String authMe = '/auth/me';
  static const String authLogout = '/auth/logout';

  // F06 - Detail Produk
  static String productDetail(int id) => '/products/$id';
  static String productReviews(int id) => '/products/$id/reviews';

  // F14 - Ulasan & Rating Produk
  static String orderItemReview(int orderItemId) =>
      '/order-items/$orderItemId/review';

  // F05 - Katalog & Pencarian Produk
  static const String catalog = '/catalog';
  static const String categories = '/categories';

  // F02 - Kelola Profil & Alamat
  static const String profile = '/profile';
  static const String profilePhoto = '/profile/photo';
  static const String addresses = '/addresses';
  static String addressDetail(int id) => '/addresses/$id';
  static String addressDefault(int id) => '/addresses/$id/default';

  // F10 - Verifikasi Pembayaran (Admin)
  static const String adminPayments = '/admin/payments';
  static String adminPaymentDetail(int id) => '/admin/payments/$id';
  static String adminPaymentApprove(int id) => '/admin/payments/$id/approve';
  static String adminPaymentReject(int id) => '/admin/payments/$id/reject';

  // F12 - Riwayat & Lacak Pesanan (Pelanggan)
  static const String orders = '/orders';
  static String orderDetail(int id) => '/orders/$id';
  static String orderConfirm(int id) => '/orders/$id/confirm';

  // F15 - Unduh Invoice
  static const String latestOrder = '/orders/latest';
  static String orderInvoice(int id) => '/orders/$id/invoice';

  // F11 - Kelola Status Pesanan (Admin)
  static const String adminOrders = '/admin/orders';
  static String adminOrderDetail(int id) => '/admin/orders/$id';
  static String adminOrderStatus(int id) => '/admin/orders/$id/status';

  // F16 - Dashboard Penjualan (Admin)
  static const String adminDashboard = '/admin/dashboard';

  // Public (F05, F06, F08)
  static const String publicCategories = '/public/categories';
  static const String publicProducts = '/public/products';
  static String publicProductDetail(int id) => '/public/products/$id';
  static const String publicCouriers = '/public/couriers';

  // Customer - Alamat & Checkout (F02, F08)
  static const String customerAddresses = '/customer/addresses';
  static String customerAddressDetail(int id) => '/customer/addresses/$id';
  static String customerAddressPrimary(int id) =>
      '/customer/addresses/$id/primary';
  static const String checkoutPreview = '/customer/checkout/preview';
  static const String checkoutStore = '/customer/checkout';
}
