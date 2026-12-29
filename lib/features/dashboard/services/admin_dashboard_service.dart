import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/auth_service.dart';
import '../../orders/models/admin_order_model.dart';
import '../../orders/services/admin_order_service.dart';
import '../models/dashboard_model.dart';

class AdminDashboardService {
  AdminDashboardService({
    ApiClient? client,
    AdminOrderService? orderService,
  })  : _client = client ?? ApiClient(tokenProvider: AuthService().getApiToken),
        _orderService = orderService ?? AdminOrderService();

  final ApiClient _client;
  final AdminOrderService _orderService;

  /// Status pesanan yang pembayarannya sudah diverifikasi / disetujui admin.
  static const Set<String> _verifiedStatuses = {
    OrderStatus.diproses,
    OrderStatus.dikirim,
    OrderStatus.selesai,
  };

  Future<DashboardSummaryModel> fetchSummary({
    required DashboardPeriod period,
  }) async {
    // Jika backend sudah menyediakan endpoint /admin/dashboard, pakai langsung.
    try {
      final response = await _client.get(
        ApiConstants.adminDashboard,
        queryParameters: {'days': period.days.toString()},
      );
      final data = response['data'] is Map<String, dynamic>
          ? response['data'] as Map<String, dynamic>
          : response;
      return DashboardSummaryModel.fromJson(data);
    } on ApiException catch (e) {
      // Jika endpoint khusus belum ada (404), hitung langsung dari /admin/orders.
      if (e.statusCode != 404) rethrow;
    }

    return _computeFromOrders(period);
  }

  Future<DashboardSummaryModel> _computeFromOrders(
    DashboardPeriod period,
  ) async {
    final orders = await _orderService.getOrders();

    final now = DateTime.now();
    final currentStart = now.subtract(Duration(days: period.days));
    final previousStart = now.subtract(Duration(days: period.days * 2));

    double currentRevenue = 0;
    double previousRevenue = 0;
    int pendingVerification = 0;
    int readyToShip = 0;
    int completed = 0;
    int cancelled = 0;

    final verifiedOrdersInPeriod = <AdminOrder>[];

    for (final order in orders) {
      final createdAt = order.createdAt;
      final inCurrentPeriod = createdAt == null || !createdAt.isBefore(currentStart);
      final inPreviousPeriod = createdAt != null &&
          !createdAt.isBefore(previousStart) &&
          createdAt.isBefore(currentStart);

      if (inCurrentPeriod) {
        switch (order.status) {
          case OrderStatus.menungguVerifikasi:
            pendingVerification++;
            break;
          case OrderStatus.diproses:
            readyToShip++;
            break;
          case OrderStatus.selesai:
            completed++;
            break;
          case OrderStatus.dibatalkan:
            cancelled++;
            break;
        }

        if (_verifiedStatuses.contains(order.status)) {
          currentRevenue += order.total;
          verifiedOrdersInPeriod.add(order);
        }
      } else if (inPreviousPeriod && _verifiedStatuses.contains(order.status)) {
        previousRevenue += order.total;
      }
    }

    // Hitung produk terlaris dari pesanan yang sudah diverifikasi admin.
    final productSales = <String, _ProductSalesAccumulator>{};
    final detailedOrders = await Future.wait(
      verifiedOrdersInPeriod.map((order) async {
        if (order.items.isNotEmpty) return order;
        try {
          return await _orderService.getOrderDetail(order.id);
        } catch (_) {
          return order;
        }
      }),
    );

    for (final order in detailedOrders) {
      for (final item in order.items) {
        final name = item.productName.trim();
        if (name.isEmpty || name == '-') continue;
        final key = item.productId != null
            ? 'id:${item.productId}'
            : 'name:${name.toLowerCase()}';
        final current = productSales[key];
        if (current == null) {
          productSales[key] = _ProductSalesAccumulator(
            productId: item.productId ?? 0,
            name: name,
            totalSold: item.quantity,
          );
        } else {
          current.totalSold += item.quantity;
        }
      }
    }

    final bestSellers = productSales.values.toList()
      ..sort((a, b) => b.totalSold.compareTo(a.totalSold));

    final growthPercent = previousRevenue > 0
        ? ((currentRevenue - previousRevenue) / previousRevenue) * 100
        : null;

    return DashboardSummaryModel(
      totalRevenue: currentRevenue,
      revenueGrowthPercent: growthPercent,
      pendingVerificationCount: pendingVerification,
      readyToShipCount: readyToShip,
      completedCount: completed,
      cancelledCount: cancelled,
      bestSellers: bestSellers
          .take(5)
          .map(
            (e) => BestSellerProductModel(
              productId: e.productId,
              name: e.name,
              totalSold: e.totalSold,
            ),
          )
          .toList(),
    );
  }
}

class _ProductSalesAccumulator {
  _ProductSalesAccumulator({
    required this.productId,
    required this.name,
    required this.totalSold,
  });

  final int productId;
  final String name;
  int totalSold;
}
