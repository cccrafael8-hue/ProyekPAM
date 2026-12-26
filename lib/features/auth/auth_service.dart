import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

class AuthService {
  static const baseUrl = 'http://10.0.2.2:8000/api'; // emulator Android
  static bool _googleReady = false;
  static String? apiToken;

  FirebaseAuth get _auth => FirebaseAuth.instance;

  Future<void> login(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
    await _loginKeApi();
  }

  Future<void> register(String name, String email, String password) async {
    final result = await _auth.createUserWithEmailAndPassword(
        email: email, password: password);
    await result.user?.updateDisplayName(name);
    await _loginKeApi();
  }

  Future<void> resetPassword(String email) =>
      _auth.sendPasswordResetEmail(email: email);

  Future<void> loginWithGoogle() async {
    if (!_googleReady) {
      await GoogleSignIn.instance.initialize();
      _googleReady = true;
    }
    final account = await GoogleSignIn.instance.authenticate();
    final credential = GoogleAuthProvider.credential(
        idToken: account.authentication.idToken);
    await _auth.signInWithCredential(credential);
    await _loginKeApi();
  }

  Future<void> logout() async {
    apiToken = null;
    if (_googleReady) await GoogleSignIn.instance.signOut();
    await _auth.signOut();
  }

  Future<void> _loginKeApi() async {
    try {
      // true = minta token baru, supaya nama saat register ikut terkirim
      final idToken = await _auth.currentUser!.getIdToken(true);
      final res = await http.post(
        Uri.parse('$baseUrl/auth/firebase'),
        headers: {'Accept': 'application/json'},
        body: {'id_token': idToken},
      ).timeout(const Duration(seconds: 15));

      if (res.statusCode != 200) {
        throw Exception('Login API gagal (${res.statusCode}): ${res.body}');
      }
      apiToken = jsonDecode(res.body)['token'];
    } catch (e) {
      print(e); // lihat penyebabnya di terminal flutter run
      await logout();
      rethrow;
    }
  }
}