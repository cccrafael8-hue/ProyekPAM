import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_response.dart';
import '../models/admin_order_model.dart';

/// Layanan Kelola Status Pesanan admin (F11).
///
/// Aturan transisi ditegakkan server; pesan error 422 diteruskan ke UI.
class AdminOrderService {
  AdminOrderService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<AdminOrder>> getOrders({String? status, String? search}) async {
    final query = <String, String>{
      if (status != null && status.isNotEmpty) 'status': status,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    };
    final uri = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.adminOrders}')
        .replace(queryParameters: query.isEmpty ? null : query);

    final res = await _client
        .get(uri, headers: ApiResponse.headers())
        .timeout(const Duration(seconds: 20));

    final decoded = ApiResponse.decode(res.body);
    if (res.statusCode != 200) {
      throw ApiResponse.exception(
        res.statusCode,
        decoded,
        'Gagal memuat daftar pesanan',
      );
    }
    final data = decoded?['data'];
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((e) => AdminOrder.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<AdminOrder> getOrderDetail(int orderId) async {
    final res = await _client
        .get(
          Uri.parse(
            '${ApiConstants.baseUrl}${ApiConstants.adminOrderDetail(orderId)}',
          ),
          headers: ApiResponse.headers(),
        )
        .timeout(const Duration(seconds: 20));

    final decoded = ApiResponse.decode(res.body);
    if (res.statusCode != 200) {
      throw ApiResponse.exception(
        res.statusCode,
        decoded,
        'Gagal memuat detail pesanan',
      );
    }
    final data = decoded?['data'];
    if (data is! Map) {
      throw Exception('Data pesanan tidak ditemukan.');
    }
    return AdminOrder.fromJson(Map<String, dynamic>.from(data));
  }

  /// Mengubah status pesanan. [status] salah satu dari
  /// `dikirim`, `selesai`, `dibatalkan` (lihat [OrderStatus]).
  Future<AdminOrder> updateStatus({
    required int orderId,
    required String status,
    String? trackingNumber,
    String? courier,
    String? cancellationReason,
  }) async {
    final res = await _client
        .put(
          Uri.parse(
            '${ApiConstants.baseUrl}${ApiConstants.adminOrderStatus(orderId)}',
          ),
          headers: ApiResponse.headers(jsonBody: true),
          body: jsonEncode({
            'status': status,
            if (trackingNumber != null && trackingNumber.trim().isNotEmpty)
              'tracking_number': trackingNumber.trim(),
            if (courier != null && courier.trim().isNotEmpty)
              'courier': courier.trim(),
            if (cancellationReason != null &&
                cancellationReason.trim().isNotEmpty)
              'cancellation_reason': cancellationReason.trim(),
          }),
        )
        .timeout(const Duration(seconds: 20));

    final decoded = ApiResponse.decode(res.body);
    if (res.statusCode != 200) {
      throw ApiResponse.exception(
        res.statusCode,
        decoded,
        'Gagal mengubah status pesanan',
      );
    }
    final data = decoded?['data'];
    if (data is Map) {
      return AdminOrder.fromJson(Map<String, dynamic>.from(data));
    }
    // Respons sukses tanpa data: ambil ulang detail agar UI akurat.
    return getOrderDetail(orderId);
  }
}
