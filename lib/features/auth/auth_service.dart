import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/api_constants.dart';
import '../../core/services/storage_service.dart';
import 'app_user.dart';

/// Dilempar ketika user mencoba login dengan email/password yang belum
/// diverifikasi lewat tautan Firebase Auth.
class EmailNotVerifiedException implements Exception {
  const EmailNotVerifiedException(this.email);
  final String email;

  @override
  String toString() =>
      'Email $email belum diverifikasi. Silakan cek kotak masuk atau spam kamu.';
}

/// Layanan autentikasi F01: Firebase Auth/Google Sign-In di sisi aplikasi,
/// lalu Firebase ID Token ditukar ke REST API untuk mendapatkan token sesi
/// dan data user beserta role-nya.
///
/// Token sesi dan data user disimpan di [SharedPreferences] dan
/// [StorageService] supaya pengguna tetap login saat aplikasi dibuka kembali
/// dan layanan fitur lain tetap dapat membaca token melalui [getApiToken].
class AuthService {
  AuthService({StorageService? storage})
      : _storage = storage ?? StorageService();

  static bool _googleReady = false;
  final StorageService _storage;

  /// Token sesi REST API yang sedang aktif (null bila belum login).
  static String? apiToken;

  /// Pengguna yang sedang login (null bila belum login).
  static AppUser? currentUser;

  static const _tokenKey = 'nusamart_api_token';
  static const _userKey = 'nusamart_user';

  FirebaseAuth get _auth => FirebaseAuth.instance;

  Future<AppUser> login(String email, String password) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    await cred.user?.reload();
    final refreshed = _auth.currentUser;
    if (refreshed != null && !refreshed.emailVerified) {
      throw EmailNotVerifiedException(refreshed.email ?? email);
    }
    return _loginKeApi();
  }

  /// Mendaftarkan akun baru dan langsung mengirim email verifikasi.
  /// Akun belum ditukar ke token API sampai email terverifikasi.
  Future<void> register(String name, String email, String password) async {
    final result = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    await result.user?.updateDisplayName(name);
    await result.user?.sendEmailVerification();
  }

  Future<void> resendVerificationEmail() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Sesi pendaftaran tidak ditemukan. Silakan daftar/masuk ulang.');
    }
    await user.sendEmailVerification();
  }

  Future<bool> checkEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  Future<AppUser> completeVerifiedLogin() => _loginKeApi();

  Future<void> resetPassword(String email) =>
      _auth.sendPasswordResetEmail(email: email);

  Future<AppUser> loginWithGoogle() async {
    if (!_googleReady) {
      await GoogleSignIn.instance.initialize(
        serverClientId:
            '503267106241-l3c9feejr8hrmemi2ljsql3dr2e6ugnj.apps.googleusercontent.com',
      );

      _googleReady = true;
    }

    final account = await GoogleSignIn.instance.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw const GoogleSignInException(
        code: GoogleSignInExceptionCode.unknownError,
        description:
            'ID token Google kosong. Pastikan Web Client ID & SHA-1 Android sudah benar di Firebase Console.',
      );
    }

    final credential = GoogleAuthProvider.credential(idToken: idToken);
    await _auth.signInWithCredential(credential);
    return _loginKeApi();
  }

  /// Menukar Firebase ID token menjadi token Sanctum Laravel dan menyimpannya.
  Future<String?> exchangeFirebaseToken() async {
    if (Firebase.apps.isEmpty || _auth.currentUser == null) return null;
    try {
      await _loginKeApi();
      return apiToken;
    } catch (_) {
      return null;
    }
  }

  /// Mengambil token Sanctum tersimpan; jika belum ada, tukar otomatis dari Firebase.
  Future<String?> getApiToken() async {
    if (apiToken != null && apiToken!.isNotEmpty) {
      return apiToken;
    }
    final saved = await _storage.getApiToken();
    if (saved != null && saved.isNotEmpty) {
      apiToken = saved;
      return saved;
    }
    final prefs = await SharedPreferences.getInstance();
    final prefToken = prefs.getString(_tokenKey);
    if (prefToken != null && prefToken.isNotEmpty) {
      apiToken = prefToken;
      await _storage.saveApiToken(prefToken);
      return prefToken;
    }
    return exchangeFirebaseToken();
  }

  /// Memulihkan sesi tersimpan saat aplikasi dibuka.
  Future<AppUser?> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    final userJson = prefs.getString(_userKey);
    if (token == null || token.isEmpty || userJson == null) {
      await _clearSession(prefs);
      return null;
    }

    AppUser savedUser;
    try {
      savedUser = AppUser.fromJson(
        Map<String, dynamic>.from(jsonDecode(userJson) as Map),
      );
    } catch (_) {
      await _clearSession(prefs);
      return null;
    }

    apiToken = token;
    currentUser = savedUser;
    await _storage.saveApiToken(token);

    try {
      final res = await http
          .get(
            Uri.parse('${ApiConstants.authBaseUrl}${ApiConstants.authMe}'),
            headers: _headers(token: token),
          )
          .timeout(const Duration(seconds: 15));

      if (res.statusCode == 401 || res.statusCode == 403) {
        await _clearSession(prefs);
        return null;
      }
      if (res.statusCode == 200) {
        final user = _parseUser(jsonDecode(res.body));
        if (user != null) {
          currentUser = user;
          await prefs.setString(_userKey, jsonEncode(user.toJson()));
          return user;
        }
      }
      return savedUser;
    } catch (e) {
      debugPrint('Validasi sesi gagal (offline?): $e');
      return savedUser;
    }
  }

  Future<void> logout() async {
    final token = apiToken;
    if (token != null && token.isNotEmpty) {
      try {
        await http
            .post(
              Uri.parse(
                '${ApiConstants.authBaseUrl}${ApiConstants.authLogout}',
              ),
              headers: _headers(token: token),
            )
            .timeout(const Duration(seconds: 10));
      } catch (e) {
        debugPrint('Logout API gagal, lanjut logout lokal: $e');
      }
    }

    final prefs = await SharedPreferences.getInstance();
    await _clearSession(prefs);

    try {
      if (_googleReady) await GoogleSignIn.instance.signOut();
    } catch (_) {}
    try {
      if (Firebase.apps.isNotEmpty) await _auth.signOut();
    } catch (_) {}
  }

  Future<AppUser> _loginKeApi() async {
    try {
      final idToken = await _auth.currentUser!.getIdToken(true);
      final res = await http
          .post(
            Uri.parse(
              '${ApiConstants.authBaseUrl}${ApiConstants.authFirebase}',
            ),
            headers: _headers(),
            body: jsonEncode({'id_token': idToken}),
          )
          .timeout(const Duration(seconds: 15));

      final decoded = _tryDecode(res.body);
      if (res.statusCode != 200) {
        throw Exception(
          _serverMessage(decoded) ??
              'Login API gagal (${res.statusCode}). Coba lagi.',
        );
      }

      final token = decoded?['token']?.toString();
      final user = _parseUser(decoded);
      if (token == null || token.isEmpty || user == null) {
        throw Exception('Respons login dari server tidak lengkap.');
      }

      apiToken = token;
      currentUser = user;
      await _storage.saveApiToken(token);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, token);
      await prefs.setString(_userKey, jsonEncode(user.toJson()));
      return user;
    } catch (e) {
      debugPrint('Login ke API gagal: $e');
      try {
        if (Firebase.apps.isNotEmpty) await _auth.signOut();
      } catch (_) {}
      final prefs = await SharedPreferences.getInstance();
      await _clearSession(prefs);
      rethrow;
    }
  }

  Future<void> _clearSession(SharedPreferences prefs) async {
    apiToken = null;
    currentUser = null;
    await _storage.deleteApiToken();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
  }

  Map<String, String> _headers({String? token}) {
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  AppUser? _parseUser(dynamic decoded) {
    if (decoded is! Map) return null;
    final raw = decoded['user'] ?? decoded['data'];
    if (raw is Map) {
      return AppUser.fromJson(Map<String, dynamic>.from(raw));
    }
    return null;
  }

  Map<String, dynamic>? _tryDecode(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return null;
  }

  String? _serverMessage(Map<String, dynamic>? decoded) {
    final message = decoded?['message']?.toString().trim();
    return (message == null || message.isEmpty) ? null : message;
  }
}
