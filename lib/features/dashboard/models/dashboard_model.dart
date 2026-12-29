enum DashboardPeriod {
  last7Days(days: 7, label: '7 Hari'),
  last30Days(days: 30, label: '30 Hari'),
  last90Days(days: 90, label: '90 Hari');

  const DashboardPeriod({required this.days, required this.label});

  final int days;
  final String label;
}

class BestSellerProductModel {
  const BestSellerProductModel({
    required this.productId,
    required this.name,
    required this.totalSold,
  });

  final int productId;
  final String name;
  final int totalSold;

  factory BestSellerProductModel.fromJson(Map<String, dynamic> json) {
    return BestSellerProductModel(
      productId: _toInt(json['product_id'] ?? json['id']),
      name: json['name']?.toString() ?? json['product_name']?.toString() ?? '-',
      totalSold: _toInt(json['total_sold'] ?? json['sold'] ?? json['qty']),
    );
  }
}

class DashboardSummaryModel {
  const DashboardSummaryModel({
    required this.totalRevenue,
    this.revenueGrowthPercent,
    required this.pendingVerificationCount,
    required this.readyToShipCount,
    required this.completedCount,
    required this.cancelledCount,
    required this.bestSellers,
  });

  final double totalRevenue;

  /// `null` jika periode sebelumnya belum memiliki pendapatan pembanding.
  final double? revenueGrowthPercent;
  final int pendingVerificationCount;
  final int readyToShipCount;
  final int completedCount;
  final int cancelledCount;
  final List<BestSellerProductModel> bestSellers;

  factory DashboardSummaryModel.empty() {
    return const DashboardSummaryModel(
      totalRevenue: 0,
      revenueGrowthPercent: null,
      pendingVerificationCount: 0,
      readyToShipCount: 0,
      completedCount: 0,
      cancelledCount: 0,
      bestSellers: [],
    );
  }

  factory DashboardSummaryModel.fromJson(Map<String, dynamic> json) {
    final counts = json['status_counts'] is Map<String, dynamic>
        ? json['status_counts'] as Map<String, dynamic>
        : (json['orders_by_status'] is Map<String, dynamic>
            ? json['orders_by_status'] as Map<String, dynamic>
            : json);

    final rawBestSellers = json['best_sellers'] ?? json['top_products'];
    final bestSellers = rawBestSellers is List
        ? rawBestSellers
            .whereType<Map<String, dynamic>>()
            .map(BestSellerProductModel.fromJson)
            .toList()
        : const <BestSellerProductModel>[];

    final rawGrowth = json['revenue_growth_percent'] ?? json['growth_percent'];

    return DashboardSummaryModel(
      totalRevenue: _toDouble(json['total_revenue'] ?? json['revenue']),
      revenueGrowthPercent: rawGrowth == null ? null : _toDouble(rawGrowth),
      pendingVerificationCount: _toInt(
        counts['menunggu_verifikasi'] ??
            counts['pending_verification'] ??
            counts['waiting_verification'] ??
            counts['perlu_verifikasi'],
      ),
      readyToShipCount: _toInt(
        counts['diproses'] ??
            counts['processing'] ??
            counts['ready_to_ship'] ??
            counts['perlu_dikirim'],
      ),
      completedCount: _toInt(
        counts['selesai'] ?? counts['completed'],
      ),
      cancelledCount: _toInt(
        counts['dibatalkan'] ?? counts['cancelled'],
      ),
      bestSellers: bestSellers,
    );
  }
}

int _toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

double _toDouble(dynamic value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}
