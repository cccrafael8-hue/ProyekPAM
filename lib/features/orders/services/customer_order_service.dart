import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_response.dart';
import '../models/admin_order_model.dart';

/// Layanan Riwayat & Lacak Pesanan pelanggan (F12).
class CustomerOrderService {
  CustomerOrderService({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  /// Mengambil daftar pesanan milik pelanggan yang sedang login.
  /// Jika [status] diisi (mis. `dikirim`), filter dikirim sebagai query param.
  Future<List<AdminOrder>> getOrders({String? status}) async {
    final query = <String, String>{
      if (status != null && status.isNotEmpty) 'status': status,
    };
    final uri = Uri.parse(
      '${ApiConstants.baseUrl}${ApiConstants.orders}',
    ).replace(queryParameters: query.isEmpty ? null : query);

    final res = await _client
        .get(uri, headers: ApiResponse.headers())
        .timeout(const Duration(seconds: 20));

    // Fallback bila backend hanya menyediakan /orders/latest
    if (res.statusCode == 404 || res.statusCode == 405) {
      final latest = await _getLatestOrderFallback();
      if (latest == null) return const [];
      if (status != null && status.isNotEmpty && latest.status != status) {
        return const [];
      }
      return [latest];
    }

    final decoded = ApiResponse.decode(res.body);
    if (res.statusCode != 200) {
      throw ApiResponse.exception(
        res.statusCode,
        decoded,
        'Gagal memuat riwayat pesanan',
      );
    }

    final dynamic raw = decoded?['data'] ?? decoded?['orders'] ?? decoded;
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => _parseNormalizedOrder(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// Mengambil detail lengkap pesanan beserta item & linimasa status.
  Future<AdminOrder> getOrderDetail(int orderId) async {
    final res = await _client
        .get(
          Uri.parse(
            '${ApiConstants.baseUrl}${ApiConstants.orderDetail(orderId)}',
          ),
          headers: ApiResponse.headers(),
        )
        .timeout(const Duration(seconds: 20));

    if (res.statusCode == 404 || res.statusCode == 405) {
      final latest = await _getLatestOrderFallback();
      if (latest != null && latest.id == orderId) return latest;
    }

    final decoded = ApiResponse.decode(res.body);
    if (res.statusCode != 200) {
      throw ApiResponse.exception(
        res.statusCode,
        decoded,
        'Gagal memuat detail pesanan',
      );
    }

    final dynamic raw = decoded?['data'] ?? decoded?['order'] ?? decoded;
    if (raw is! Map) {
      throw Exception('Data pesanan tidak ditemukan.');
    }
    return _parseNormalizedOrder(Map<String, dynamic>.from(raw));
  }

  /// Konfirmasi pesanan telah diterima oleh pelanggan (status -> `selesai`).
  Future<AdminOrder> confirmReceived(int orderId) async {
    final res = await _client
        .post(
          Uri.parse(
            '${ApiConstants.baseUrl}${ApiConstants.orderConfirm(orderId)}',
          ),
          headers: ApiResponse.headers(jsonBody: true),
          body: jsonEncode({}),
        )
        .timeout(const Duration(seconds: 20));

    final decoded = ApiResponse.decode(res.body);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiResponse.exception(
        res.statusCode,
        decoded,
        'Gagal mengonfirmasi pesanan diterima',
      );
    }

    final dynamic raw = decoded?['data'] ?? decoded?['order'];
    if (raw is Map) {
      return _parseNormalizedOrder(Map<String, dynamic>.from(raw));
    }
    return getOrderDetail(orderId);
  }

  Future<AdminOrder?> _getLatestOrderFallback() async {
    final res = await _client
        .get(
          Uri.parse('${ApiConstants.baseUrl}${ApiConstants.latestOrder}'),
          headers: ApiResponse.headers(),
        )
        .timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) return null;
    final decoded = ApiResponse.decode(res.body);
    final dynamic raw = decoded?['order'] ?? decoded?['data'];
    if (raw is! Map) return null;
    return _parseNormalizedOrder(Map<String, dynamic>.from(raw));
  }

  /// Menyamakan format respons API lama (`/orders/latest` pakai `number`,
  /// status huruf kapital) dengan format standar [AdminOrder].
  AdminOrder _parseNormalizedOrder(Map<String, dynamic> json) {
    final normalized = Map<String, dynamic>.from(json);
    normalized['order_number'] ??= normalized['number'];
    normalized['status'] = normalizeStatus(normalized['status']?.toString());
    if (normalized['status_logs'] is List) {
      normalized['status_logs'] = (normalized['status_logs'] as List)
          .whereType<Map>()
          .map((e) {
            final log = Map<String, dynamic>.from(e);
            log['status'] = normalizeStatus(log['status']?.toString());
            return log;
          })
          .toList();
    }
    return AdminOrder.fromJson(normalized);
  }

  static String normalizeStatus(String? raw) {
    final s = (raw ?? '').trim().toLowerCase().replaceAll(' ', '_');
    switch (s) {
      case 'menunggu_pembayaran':
      case 'pending':
        return OrderStatus.menungguPembayaran;
      case 'menunggu_verifikasi':
      case 'waiting_verification':
        return OrderStatus.menungguVerifikasi;
      case 'diproses':
      case 'processing':
      case 'paid':
        return OrderStatus.diproses;
      case 'dikirim':
      case 'shipped':
        return OrderStatus.dikirim;
      case 'selesai':
      case 'completed':
      case 'delivered':
        return OrderStatus.selesai;
      case 'dibatalkan':
      case 'cancelled':
      case 'canceled':
      case 'ditolak':
        return OrderStatus.dibatalkan;
      default:
        return s;
    }
  }
}

