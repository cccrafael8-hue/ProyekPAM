import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/api_constants.dart';
import 'app_user.dart';

/// Layanan autentikasi F01: Firebase Auth/Google Sign-In di sisi aplikasi,
/// lalu Firebase ID Token ditukar ke REST API untuk mendapatkan token sesi
/// dan data user beserta role-nya.
///
/// Token sesi dan data user disimpan di [SharedPreferences] supaya pengguna
/// tetap login saat aplikasi dibuka kembali (sesuai PRD F01).
class AuthService {
  static bool _googleReady = false;

  /// Token sesi REST API yang sedang aktif (null bila belum login).
  static String? apiToken;

  /// Pengguna yang sedang login (null bila belum login).
  static AppUser? currentUser;

  static const _tokenKey = 'nusamart_api_token';
  static const _userKey = 'nusamart_user';

  FirebaseAuth get _auth => FirebaseAuth.instance;

  Future<AppUser> login(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
    return _loginKeApi();
  }

  Future<AppUser> register(String name, String email, String password) async {
    final result = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    await result.user?.updateDisplayName(name);
    return _loginKeApi();
  }

  Future<void> resetPassword(String email) =>
      _auth.sendPasswordResetEmail(email: email);

  Future<AppUser> loginWithGoogle() async {
    if (!_googleReady) {
      await GoogleSignIn.instance.initialize();
      _googleReady = true;
    }
    final account = await GoogleSignIn.instance.authenticate();
    final credential = GoogleAuthProvider.credential(
      idToken: account.authentication.idToken,
    );
    await _auth.signInWithCredential(credential);
    return _loginKeApi();
  }

  /// Memulihkan sesi tersimpan saat aplikasi dibuka.
  ///
  /// Mengembalikan [AppUser] bila sesi masih ada, atau null bila belum login
  /// / sesi sudah tidak valid (401 dari API, sesi lokal dihapus).
  ///
  /// Bila server tidak terjangkau (offline/timeout), user tersimpan tetap
  /// dikembalikan agar pengguna tidak terkunci di luar aplikasi hanya karena
  /// koneksi; token akan divalidasi ulang oleh endpoint yang dipanggil
  /// berikutnya.
  Future<AppUser?> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    final userJson = prefs.getString(_userKey);
    if (token == null || token.isEmpty || userJson == null) {
      apiToken = null;
      currentUser = null;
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
      // Respons lain yang tidak terduga: pakai sesi tersimpan.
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
        // Logout lokal tetap dilanjutkan walau API tidak terjangkau.
        debugPrint('Logout API gagal, lanjut logout lokal: $e');
      }
    }

    final prefs = await SharedPreferences.getInstance();
    await _clearSession(prefs);

    try {
      if (_googleReady) await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Abaikan: sesi Firebase tetap di-sign-out di bawah.
    }
    try {
      await _auth.signOut();
    } catch (_) {
      // Firebase mungkin belum terinisialisasi; sesi lokal sudah dibersihkan.
    }
  }

  /// Menukar Firebase ID Token dengan token sesi + user dari REST API,
  /// lalu menyimpannya secara lokal.
  Future<AppUser> _loginKeApi() async {
    try {
      // true = minta token baru, supaya nama saat register ikut terkirim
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
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, token);
      await prefs.setString(_userKey, jsonEncode(user.toJson()));
      return user;
    } catch (e) {
      debugPrint('Login ke API gagal: $e');
      // Jangan tinggalkan sesi Firebase menggantung bila API menolak.
      try {
        await _auth.signOut();
      } catch (_) {}
      final prefs = await SharedPreferences.getInstance();
      await _clearSession(prefs);
      rethrow;
    }
  }

  Future<void> _clearSession(SharedPreferences prefs) async {
    apiToken = null;
    currentUser = null;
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

  /// User bisa berada di `user` (respons login) atau `data` (respons /me).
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
    } catch (_) {
      // Body bukan JSON; pesan error memakai fallback.
    }
    return null;
  }

  String? _serverMessage(Map<String, dynamic>? decoded) {
    final message = decoded?['message']?.toString().trim();
    return (message == null || message.isEmpty) ? null : message;
  }
}
