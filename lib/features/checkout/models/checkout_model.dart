class CheckoutAddressModel {
  const CheckoutAddressModel({
    required this.id,
    required this.recipientName,
    required this.phone,
    required this.fullAddress,
    this.isPrimary = false,
  });

  final int id;
  final String recipientName;
  final String phone;
  final String fullAddress;
  final bool isPrimary;

  factory CheckoutAddressModel.fromJson(Map<String, dynamic> json) {
    final full = json['full_address']?.toString().trim();
    final parts = [
      json['address']?.toString(),
      json['district']?.toString(),
      json['province']?.toString() ?? json['city']?.toString(),
      json['postal_code']?.toString(),
    ].where((e) => e != null && e.trim().isNotEmpty).map((e) => e!.trim()).toList();
    return CheckoutAddressModel(
      id: _toInt(json['id']),
      recipientName: json['recipient_name']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      fullAddress: (full != null && full.isNotEmpty) ? full : parts.join(', '),
      isPrimary: json['is_primary'] == true ||
          json['is_primary'] == 1 ||
          json['is_default'] == true ||
          json['is_default'] == 1,
    );
  }
}

class ShippingCourierModel {
  const ShippingCourierModel({
    required this.id,
    required this.code,
    required this.name,
    required this.etd,
    required this.ratePerKg,
    this.estimatedCost,
  });

  final int id;
  final String code;
  final String name;
  final String etd;
  final double ratePerKg;
  final double? estimatedCost;

  String get displayName => '$name (Estimasi $etd)';

  double costForWeight(int weightGrams) {
    if (estimatedCost != null) return estimatedCost!;
    if (weightGrams <= 0) return ratePerKg;
    final billedKg = (weightGrams / 1000).ceil();
    return ratePerKg * (billedKg < 1 ? 1 : billedKg);
  }

  factory ShippingCourierModel.fromJson(Map<String, dynamic> json) {
    return ShippingCourierModel(
      id: _toInt(json['id']),
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      etd: json['etd']?.toString() ?? '2–3 hari',
      ratePerKg: _toDouble(json['rate_per_kg']),
      estimatedCost: json['estimated_cost'] == null
          ? null
          : _toDouble(json['estimated_cost']),
    );
  }
}

class CheckoutCartItemInput {
  const CheckoutCartItemInput({
    required this.productId,
    required this.productName,
    required this.qty,
    required this.clientPrice,
    required this.weightGrams,
  });

  final int productId;
  final String productName;
  final int qty;
  final double clientPrice;
  final int weightGrams;

  double get subtotal => clientPrice * qty;
  int get totalWeightGrams => weightGrams * qty;

  CheckoutCartItemInput copyWith({
    int? qty,
    double? clientPrice,
    int? weightGrams,
  }) {
    return CheckoutCartItemInput(
      productId: productId,
      productName: productName,
      qty: qty ?? this.qty,
      clientPrice: clientPrice ?? this.clientPrice,
      weightGrams: weightGrams ?? this.weightGrams,
    );
  }

  Map<String, dynamic> toPayload() {
    return {
      'product_id': productId,
      'qty': qty,
      'client_price': clientPrice,
    };
  }
}

class CheckoutVoucherInfo {
  const CheckoutVoucherInfo({
    required this.code,
    required this.discountAmount,
    this.discountType,
  });

  final String code;
  final double discountAmount;
  final String? discountType;

  factory CheckoutVoucherInfo.fromJson(Map<String, dynamic> json) {
    return CheckoutVoucherInfo(
      code: json['code']?.toString() ?? '',
      discountAmount: _toDouble(json['discount_amount']),
      discountType: json['discount_type']?.toString(),
    );
  }
}

class StockAdjustmentItem {
  const StockAdjustmentItem({
    required this.productId,
    required this.productName,
    required this.type,
    required this.oldQty,
    required this.newQty,
    required this.oldPrice,
    required this.newPrice,
    required this.availableStock,
    required this.message,
  });

  final int productId;
  final String productName;

  /// 'stock_changed' | 'out_of_stock' | 'price_changed'
  final String type;
  final int oldQty;
  final int newQty;
  final double oldPrice;
  final double newPrice;
  final int availableStock;
  final String message;

  factory StockAdjustmentItem.fromJson(Map<String, dynamic> json) {
    return StockAdjustmentItem(
      productId: _toInt(json['product_id']),
      productName: json['product_name']?.toString() ?? 'Produk',
      type: json['type']?.toString() ?? 'stock_changed',
      oldQty: _toInt(json['old_qty']),
      newQty: _toInt(json['new_qty']),
      oldPrice: _toDouble(json['old_price']),
      newPrice: _toDouble(json['new_price']),
      availableStock: _toInt(json['available_stock']),
      message: json['message']?.toString() ?? '',
    );
  }
}

class CheckoutSummaryModel {
  const CheckoutSummaryModel({
    required this.totalQty,
    required this.totalWeightGrams,
    required this.subtotal,
    required this.shippingCost,
    required this.discountAmount,
    required this.total,
    this.voucher,
    this.hasAdjustments = false,
    this.adjustments = const [],
    this.adjustmentMessage,
  });

  final int totalQty;
  final int totalWeightGrams;
  final double subtotal;
  final double shippingCost;
  final double discountAmount;
  final double total;
  final CheckoutVoucherInfo? voucher;
  final bool hasAdjustments;
  final List<StockAdjustmentItem> adjustments;
  final String? adjustmentMessage;

  factory CheckoutSummaryModel.fromJson(Map<String, dynamic> json) {
    final rawAdjustments = json['adjustments'];
    final adjustments = rawAdjustments is List
        ? rawAdjustments
            .whereType<Map<String, dynamic>>()
            .map(StockAdjustmentItem.fromJson)
            .toList()
        : const <StockAdjustmentItem>[];

    final voucherJson = json['voucher'];

    return CheckoutSummaryModel(
      totalQty: _toInt(json['total_qty']),
      totalWeightGrams: _toInt(json['total_weight_grams']),
      subtotal: _toDouble(json['subtotal']),
      shippingCost: _toDouble(json['shipping_cost']),
      discountAmount: _toDouble(json['discount_amount']),
      total: _toDouble(json['total']),
      voucher: voucherJson is Map<String, dynamic>
          ? CheckoutVoucherInfo.fromJson(voucherJson)
          : null,
      hasAdjustments:
          json['has_adjustments'] == true || adjustments.isNotEmpty,
      adjustments: adjustments,
      adjustmentMessage: json['adjustment_message']?.toString(),
    );
  }
}

class CreatedOrderModel {
  const CreatedOrderModel({
    required this.id,
    required this.orderNumber,
    required this.status,
    required this.total,
    this.paymentDeadline,
  });

  final int id;
  final String orderNumber;
  final String status;
  final double total;
  final DateTime? paymentDeadline;

  factory CreatedOrderModel.fromJson(Map<String, dynamic> json) {
    return CreatedOrderModel(
      id: _toInt(json['id']),
      orderNumber: json['order_number']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending_payment',
      total: _toDouble(json['total']),
      paymentDeadline: json['payment_deadline'] == null
          ? null
          : DateTime.tryParse(json['payment_deadline'].toString()),
    );
  }
}

/// Respons khusus saat server mengembalikan HTTP 409 (stok/harga berubah).
class CheckoutConflictException implements Exception {
  const CheckoutConflictException({
    required this.message,
    required this.adjustments,
  });

  final String message;
  final List<StockAdjustmentItem> adjustments;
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

