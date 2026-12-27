/// Status pesanan NusaMart (F11) beserta label Bahasa Indonesianya.
class OrderStatus {
  OrderStatus._();

  static const menungguPembayaran = 'menunggu_pembayaran';
  static const menungguVerifikasi = 'menunggu_verifikasi';
  static const diproses = 'diproses';
  static const dikirim = 'dikirim';
  static const selesai = 'selesai';
  static const dibatalkan = 'dibatalkan';

  static const semua = [
    menungguPembayaran,
    menungguVerifikasi,
    diproses,
    dikirim,
    selesai,
    dibatalkan,
  ];

  static String label(String status) {
    switch (status) {
      case menungguPembayaran:
        return 'Menunggu Pembayaran';
      case menungguVerifikasi:
        return 'Menunggu Verifikasi';
      case diproses:
        return 'Diproses';
      case dikirim:
        return 'Dikirim';
      case selesai:
        return 'Selesai';
      case dibatalkan:
        return 'Dibatalkan';
      default:
        return status;
    }
  }
}

/// Satu item pada detail pesanan admin.
class AdminOrderItem {
  const AdminOrderItem({
    required this.id,
    this.productId,
    required this.productName,
    required this.price,
    required this.quantity,
    required this.subtotal,
  });

  final int id;
  final int? productId;
  final String productName;
  final double price;
  final int quantity;
  final double subtotal;

  factory AdminOrderItem.fromJson(Map<String, dynamic> json) {
    final quantity = _toInt(json['quantity'] ?? json['qty']);
    final price = _toDouble(json['price']);
    return AdminOrderItem(
      id: _toInt(json['id']),
      productId: _toIntOrNull(json['product_id']),
      productName: json['product_name']?.toString() ?? '-',
      price: price,
      quantity: quantity,
      subtotal: json['subtotal'] == null
          ? price * quantity
          : _toDouble(json['subtotal']),
    );
  }
}

/// Satu catatan linimasa perubahan status pesanan.
class OrderStatusLog {
  const OrderStatusLog({
    required this.id,
    required this.status,
    this.note,
    this.createdAt,
  });

  final int id;
  final String status;
  final String? note;
  final DateTime? createdAt;

  String get statusLabel => OrderStatus.label(status);

  factory OrderStatusLog.fromJson(Map<String, dynamic> json) {
    return OrderStatusLog(
      id: _toInt(json['id']),
      status: json['status']?.toString() ?? '',
      note: json['note']?.toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }
}

/// Pesanan pada daftar & detail Kelola Status Pesanan admin (F11).
class AdminOrder {
  const AdminOrder({
    required this.id,
    required this.orderNumber,
    required this.status,
    this.statusLabelFromApi,
    required this.total,
    this.subtotal,
    this.shippingCost,
    this.courier,
    this.trackingNumber,
    this.cancellationReason,
    this.createdAt,
    this.customerId,
    this.customerName,
    this.customerEmail,
    this.itemsCount = 0,
    this.addressSnapshot,
    this.items = const [],
    this.statusLogs = const [],
  });

  final int id;
  final String orderNumber;
  final String status;
  final String? statusLabelFromApi;
  final double total;
  final double? subtotal;
  final double? shippingCost;
  final String? courier;
  final String? trackingNumber;
  final String? cancellationReason;
  final DateTime? createdAt;
  final int? customerId;
  final String? customerName;
  final String? customerEmail;
  final int itemsCount;

  /// Snapshot alamat saat checkout; bentuknya bisa Map atau String JSON.
  final dynamic addressSnapshot;
  final List<AdminOrderItem> items;
  final List<OrderStatusLog> statusLogs;

  String get statusLabel =>
      (statusLabelFromApi != null && statusLabelFromApi!.isNotEmpty)
      ? statusLabelFromApi!
      : OrderStatus.label(status);

  int get totalItems => items.isNotEmpty
      ? items.fold(0, (sum, item) => sum + item.quantity)
      : itemsCount;

  /// Alamat ringkas dari snapshot, bila tersedia.
  String? get addressSummary {
    final snapshot = addressSnapshot;
    if (snapshot is String && snapshot.trim().isNotEmpty) return snapshot;
    if (snapshot is Map) {
      final parts =
          [
                snapshot['full_address'] ??
                    snapshot['address'] ??
                    snapshot['detail'],
                snapshot['city'],
                snapshot['postal_code'],
              ]
              .where((e) => e != null && e.toString().trim().isNotEmpty)
              .map((e) => e.toString())
              .toList();
      if (parts.isNotEmpty) return parts.join(', ');
    }
    return null;
  }

  factory AdminOrder.fromJson(Map<String, dynamic> json) {
    final user = json['user'];
    final rawItems = json['items'];
    final rawLogs = json['status_logs'];
    return AdminOrder(
      id: _toInt(json['id']),
      orderNumber: json['order_number']?.toString() ?? '-',
      status: json['status']?.toString() ?? '',
      statusLabelFromApi: json['status_label']?.toString(),
      total: _toDouble(json['total']),
      subtotal: json['subtotal'] == null ? null : _toDouble(json['subtotal']),
      shippingCost: json['shipping_cost'] == null
          ? null
          : _toDouble(json['shipping_cost']),
      courier: json['courier']?.toString(),
      trackingNumber: json['tracking_number']?.toString(),
      cancellationReason: json['cancellation_reason']?.toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      customerId: user is Map ? _toIntOrNull(user['id']) : null,
      customerName: user is Map ? user['name']?.toString() : null,
      customerEmail: user is Map ? user['email']?.toString() : null,
      itemsCount: _toInt(json['items_count']),
      addressSnapshot: json['address_snapshot'],
      items: rawItems is List
          ? rawItems
                .whereType<Map>()
                .map(
                  (e) => AdminOrderItem.fromJson(Map<String, dynamic>.from(e)),
                )
                .toList()
          : const [],
      statusLogs: rawLogs is List
          ? rawLogs
                .whereType<Map>()
                .map(
                  (e) => OrderStatusLog.fromJson(Map<String, dynamic>.from(e)),
                )
                .toList()
          : const [],
    );
  }
}

int _toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

int? _toIntOrNull(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString());
}

double _toDouble(dynamic value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}
