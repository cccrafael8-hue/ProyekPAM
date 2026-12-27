import 'dart:convert';

import '../../features/auth/auth_service.dart';

/// Helper kecil untuk respons REST API NusaMart berbentuk
/// `{success, message, data}` yang dipakai fitur F06, F11, dan F14.
class ApiResponse {
  ApiResponse._();

  static Map<String, String> headers({bool jsonBody = false}) {
    final token = AuthService.apiToken;
    return {
      'Accept': 'application/json',
      if (jsonBody) 'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  /// Decode body JSON menjadi Map; null bila body bukan objek JSON.
  static Map<String, dynamic>? decode(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {
      // Body bukan JSON.
    }
    return null;
  }

  /// Pesan error dari server (`message`), bila ada.
  static String? message(Map<String, dynamic>? decoded) {
    final message = decoded?['message']?.toString().trim();
    return (message == null || message.isEmpty) ? null : message;
  }

  /// Exception dengan pesan server bila tersedia, selain itu [fallback].
  static Exception exception(
    int statusCode,
    Map<String, dynamic>? decoded,
    String fallback,
  ) {
    return Exception(message(decoded) ?? '$fallback ($statusCode).');
  }
}
