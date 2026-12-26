import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../constants/api_constants.dart';
import 'api_exception.dart';

/// Data file untuk kebutuhan multipart upload.
class MultipartFileData {
  const MultipartFileData({
    required this.bytes,
    required this.fileName,
    required this.fieldName,
  });

  final Uint8List bytes;
  final String fileName;
  final String fieldName;
}

class ApiClient {
  ApiClient({this.baseUrl = ApiConstants.baseUrl, this.tokenProvider});

  final String baseUrl;
  final Future<String?> Function()? tokenProvider;

  // GET
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? queryParameters,
  }) {
    return _send('GET', path, queryParameters: queryParameters);
  }

  // POST JSON
  Future<Map<String, dynamic>> post(String path, {Map<String, dynamic>? body}) {
    return _send('POST', path, body: body);
  }

  // PUT JSON
  Future<Map<String, dynamic>> put(String path, {Map<String, dynamic>? body}) {
    return _send('PUT', path, body: body);
  }

  // PATCH JSON
  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
  }) {
    return _send('PATCH', path, body: body);
  }

  // DELETE
  Future<Map<String, dynamic>> delete(String path) {
    return _send('DELETE', path);
  }

  /// POST multipart untuk mengirim data produk dan banyak foto.
  Future<Map<String, dynamic>> postMultipart(
    String path, {
    required Map<String, dynamic> fields,
    List<MultipartFileData> files = const [],
  }) async {
    final normalizedBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;

    final normalizedPath = path.startsWith('/') ? path : '/$path';

    final uri = Uri.parse('$normalizedBase$normalizedPath');

    final boundary =
        '----FlutterBoundary${DateTime.now().microsecondsSinceEpoch}';

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 20);

    try {
      final request = await client.postUrl(uri);

      request.headers.set(HttpHeaders.acceptHeader, 'application/json');

      request.headers.set(
        HttpHeaders.contentTypeHeader,
        'multipart/form-data; boundary=$boundary',
      );

      // Authorization token.
      final token = await tokenProvider?.call();

      if (token != null && token.isNotEmpty) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }

      final body = BytesBuilder();

      // Mengirim field teks produk.
      for (final entry in fields.entries) {
        if (entry.value == null) continue;

        final value = entry.value is bool
            ? (entry.value ? '1' : '0')
            : entry.value.toString();

        body.add(
          utf8.encode(
            '--$boundary\r\n'
            'Content-Disposition: form-data; name="${entry.key}"\r\n'
            '\r\n'
            '$value\r\n',
          ),
        );
      }

      // Mengirim semua file foto.
      for (final file in files) {
        final safeFileName = file.fileName.replaceAll('"', '');

        body.add(
          utf8.encode(
            '--$boundary\r\n'
            'Content-Disposition: form-data; '
            'name="${file.fieldName}"; '
            'filename="$safeFileName"\r\n'
            'Content-Type: ${_imageMimeType(safeFileName)}\r\n'
            '\r\n',
          ),
        );

        body.add(file.bytes);
        body.add(utf8.encode('\r\n'));
      }

      // Penutup multipart.
      body.add(utf8.encode('--$boundary--\r\n'));

      request.add(body.takeBytes());

      // Mengambil respons Laravel.
      final response = await request.close();

      final responseBody = await response.transform(utf8.decoder).join();

      final statusCode = response.statusCode;

      Map<String, dynamic> decoded = {};

      if (responseBody.isNotEmpty) {
        final json = jsonDecode(responseBody);

        if (json is Map<String, dynamic>) {
          decoded = json;
        } else {
          decoded = {'data': json};
        }
      }

      if (statusCode >= 200 && statusCode < 300) {
        return decoded;
      }

      final message =
          decoded['message']?.toString() ??
          'Terjadi kesalahan pada server ($statusCode)';

      final errors = decoded['errors'] is Map<String, dynamic>
          ? decoded['errors'] as Map<String, dynamic>
          : null;

      throw ApiException(message, statusCode: statusCode, errors: errors);
    } on SocketException {
      throw const ApiException(
        'Tidak dapat terhubung ke server API. '
        'Pastikan Laravel sedang berjalan.',
      );
    } on FormatException {
      throw const ApiException('Format respons dari server tidak valid.');
    } on HttpException catch (e) {
      throw ApiException(e.message);
    } finally {
      client.close(force: true);
    }
  }

  /// Menentukan MIME type berdasarkan ekstensi file.
  String _imageMimeType(String fileName) {
    final extension = fileName.split('.').last.toLowerCase();

    switch (extension) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      default:
        return 'application/octet-stream';
    }
  }

  /// Mengirim request JSON biasa.
  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, String>? queryParameters,
    Map<String, dynamic>? body,
  }) async {
    final normalizedBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;

    final normalizedPath = path.startsWith('/') ? path : '/$path';

    var uri = Uri.parse('$normalizedBase$normalizedPath');

    if (queryParameters != null && queryParameters.isNotEmpty) {
      uri = uri.replace(queryParameters: queryParameters);
    }

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 12);

    try {
      final request = await client.openUrl(method, uri);

      request.headers.set(HttpHeaders.acceptHeader, 'application/json');

      request.headers.set(
        HttpHeaders.contentTypeHeader,
        'application/json; charset=utf-8',
      );

      final token = await tokenProvider?.call();

      if (token != null && token.isNotEmpty) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }

      if (body != null) {
        request.add(utf8.encode(jsonEncode(body)));
      }

      final response = await request.close();

      final responseBody = await response.transform(utf8.decoder).join();

      final statusCode = response.statusCode;

      Map<String, dynamic> decoded = {};

      if (responseBody.isNotEmpty) {
        final json = jsonDecode(responseBody);

        if (json is Map<String, dynamic>) {
          decoded = json;
        } else {
          decoded = {'data': json};
        }
      }

      if (statusCode >= 200 && statusCode < 300) {
        return decoded;
      }

      final message =
          decoded['message']?.toString() ??
          'Terjadi kesalahan pada server ($statusCode)';

      final errors = decoded['errors'] is Map<String, dynamic>
          ? decoded['errors'] as Map<String, dynamic>
          : null;

      throw ApiException(message, statusCode: statusCode, errors: errors);
    } on SocketException {
      throw const ApiException(
        'Tidak dapat terhubung ke server API. '
        'Pastikan Laravel sedang berjalan.',
      );
    } on FormatException {
      throw const ApiException('Format respons dari server tidak valid.');
    } on HttpException catch (e) {
      throw ApiException(e.message);
    } finally {
      client.close(force: true);
    }
  }
}
