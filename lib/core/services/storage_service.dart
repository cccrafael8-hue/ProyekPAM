import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class StorageService {
  StorageService({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const String _apiTokenKey = 'api_token';

  final FlutterSecureStorage _storage;

  Future<void> saveApiToken(String token) {
    return _storage.write(key: _apiTokenKey, value: token);
  }

  Future<String?> getApiToken() {
    return _storage.read(key: _apiTokenKey);
  }

  Future<void> deleteApiToken() {
    return _storage.delete(key: _apiTokenKey);
  }
}

