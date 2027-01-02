import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/auth_service.dart';
import '../models/checkout_model.dart';

class CheckoutService {
  CheckoutService({ApiClient? client})
      : _client = client ??
            ApiClient(tokenProvider: AuthService().getApiToken);

  final ApiClient _client;

  Future<List<CheckoutAddressModel>> fetchAddresses() async {
    try {
      final response = await _client.get(ApiConstants.customerAddresses);
      final list = _extractList(response['data'] ?? response);
      if (list.isNotEmpty) {
        return list
            .whereType<Map<String, dynamic>>()
            .map(CheckoutAddressModel.fromJson)
            .toList();
      }
    } catch (_) {
      // Fallback ke endpoint F02 /addresses bila /customer/addresses tidak tersedia.
    }
    final response = await _client.get(ApiConstants.addresses);
    final list = _extractList(response['data'] ?? response);
    return list
        .whereType<Map<String, dynamic>>()
        .map(CheckoutAddressModel.fromJson)
        .toList();
  }

  Future<CheckoutAddressModel> createAddress({
    required String recipientName,
    required String phone,
    required String fullAddress,
    bool isPrimary = false,
  }) async {
    final response = await _client.post(
      ApiConstants.customerAddresses,
      body: {
        'recipient_name': recipientName.trim(),
        'phone': phone.trim(),
        'full_address': fullAddress.trim(),
        'is_primary': isPrimary,
      },
    );
    return CheckoutAddressModel.fromJson(
      response['data'] as Map<String, dynamic>,
    );
  }

  Future<CheckoutAddressModel> updateAddress({
    required int id,
    required String recipientName,
    required String phone,
    required String fullAddress,
    bool? isPrimary,
  }) async {
    final response = await _client.put(
      ApiConstants.customerAddressDetail(id),
      body: {
        'recipient_name': recipientName.trim(),
        'phone': phone.trim(),
        'full_address': fullAddress.trim(),
        if (isPrimary != null) 'is_primary': isPrimary,
      },
    );
    return CheckoutAddressModel.fromJson(
      response['data'] as Map<String, dynamic>,
    );
  }

  Future<CheckoutAddressModel> setPrimaryAddress(int id) async {
    final response = await _client.patch(
      ApiConstants.customerAddressPrimary(id),
    );
    return CheckoutAddressModel.fromJson(
      response['data'] as Map<String, dynamic>,
    );
  }

  Future<void> deleteAddress(int id) async {
    await _client.delete(ApiConstants.customerAddressDetail(id));
  }

  static const List<ShippingCourierModel> defaultCouriers = [
    ShippingCourierModel(
      id: 1,
      code: 'jne_reg',
      name: 'JNE Reguler',
      etd: '2–3 hari',
      ratePerKg: 18000,
    ),
    ShippingCourierModel(
      id: 2,
      code: 'jnt_exp',
      name: 'J&T Express',
      etd: '2–4 hari',
      ratePerKg: 16000,
    ),
    ShippingCourierModel(
      id: 3,
      code: 'sicepat_fast',
      name: 'SiCepat Best',
      etd: '1 hari',
      ratePerKg: 28000,
    ),
  ];

  Future<List<ShippingCourierModel>> fetchCouriers() async {
    for (final endpoint in [ApiConstants.publicCouriers, '/couriers']) {
      try {
        final response = await _client.get(endpoint);
        final list = _extractList(response['data'] ?? response);
        final parsed = list
            .whereType<Map<String, dynamic>>()
            .map(ShippingCourierModel.fromJson)
            .toList();
        if (parsed.isNotEmpty) return parsed;
      } catch (_) {}
    }
    return defaultCouriers;
  }

  Future<CheckoutSummaryModel> previewCheckout({
    required List<CheckoutCartItemInput> items,
    required int addressId,
    required String courierCode,
    String? voucherCode,
  }) async {
    final response = await _client.post(
      ApiConstants.checkoutPreview,
      body: {
        'address_id': addressId,
        'courier_code': courierCode,
        'voucher_code':
            voucherCode?.trim().isEmpty == true ? null : voucherCode?.trim(),
        'items': items.map((e) => e.toPayload()).toList(),
      },
    );

    return CheckoutSummaryModel.fromJson(
      response['data'] as Map<String, dynamic>,
    );
  }

  Future<CreatedOrderModel> createOrder({
    required List<CheckoutCartItemInput> items,
    required int addressId,
    required String courierCode,
    String? voucherCode,
    String? notes,
  }) async {
    try {
      final response = await _client.post(
        ApiConstants.checkoutStore,
        body: {
          'address_id': addressId,
          'courier_code': courierCode,
          'voucher_code':
              voucherCode?.trim().isEmpty == true ? null : voucherCode?.trim(),
          'notes': notes?.trim().isEmpty == true ? null : notes?.trim(),
          'items': items.map((e) => e.toPayload()).toList(),
        },
      );

      return CreatedOrderModel.fromJson(
        response['data'] as Map<String, dynamic>,
      );
    } on ApiException catch (e) {
      if (e.statusCode == 409 && e.errors != null) {
        final rawAdjustments = e.errors!['adjustments'];
        final adjustments = rawAdjustments is List
            ? rawAdjustments
                .whereType<Map<String, dynamic>>()
                .map(StockAdjustmentItem.fromJson)
                .toList()
            : const <StockAdjustmentItem>[];
        throw CheckoutConflictException(
          message: e.message,
          adjustments: adjustments,
        );
      }
      rethrow;
    }
  }

  List<dynamic> _extractList(dynamic data) {
    if (data is List<dynamic>) return data;
    if (data is Map<String, dynamic> && data['data'] is List<dynamic>) {
      return data['data'] as List<dynamic>;
    }
    return const [];
  }
}

