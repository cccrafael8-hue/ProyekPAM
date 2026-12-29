import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/theme.dart';
import '../../shared/widgets/admin_shell.dart';
import 'app_user.dart';
import 'auth_service.dart';
import 'home_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _auth = AuthService();
  bool _register = false, _hidden = true, _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<AppUser> Function() action) async {
    setState(() => _loading = true);
    try {
      final user = await action();
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => user.isAdmin ? const AdminShell() : const HomePage(),
        ),
      );
    } on GoogleSignInException catch (e) {
      if (e.code != GoogleSignInExceptionCode.canceled) {
        final detail = e.description ?? '';
        _showError(
          'Google Sign-In gagal (${e.code.name})'
          '${detail.isNotEmpty ? ': $detail' : ''}',
        );
      }
    } on FirebaseAuthException catch (e) {
      _showError(_pesanErrorFirebase(e));
    } catch (e) {
      _showError(_pesanError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Memetakan kode error Firebase Auth ke pesan Bahasa Indonesia.
  String _pesanErrorFirebase(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'Email sudah terdaftar. Silakan masuk.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email belum terdaftar atau kata sandi tidak sesuai. '
            'Periksa kembali data Anda atau coba masuk lewat Google.';
      case 'user-not-found':
        return 'Akun dengan email ini belum terdaftar. Silakan daftar baru.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah. Gunakan minimal 6 karakter.';
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'network-request-failed':
        return 'Koneksi internet terputus. '
            'Periksa jaringan Anda lalu coba lagi.';
      case 'user-disabled':
        return 'Akun ini telah dinonaktifkan. Hubungi admin toko.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.';
      default:
        return 'Autentikasi gagal. Coba lagi.';
    }
  }

  /// Pesan dari Exception API sudah berbahasa Indonesia dari server.
  String _pesanError(Object e) {
    final pesan = e.toString().replaceFirst('Exception: ', '').trim();
    return pesan.isEmpty ? 'Terjadi kesalahan. Coba lagi.' : pesan;
  }

  void _submit() {
    final email = _email.text.trim(), password = _password.text;
    if (email.isEmpty ||
        password.isEmpty ||
        (_register && _name.text.trim().isEmpty)) {
      _showError('Semua kolom wajib diisi.');
      return;
    }
    final emailValid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
    if (!emailValid) {
      _showError('Format email tidak valid.');
      return;
    }
    if (password.length < 6) {
      _showError('Kata sandi minimal 6 karakter.');
      return;
    }
    if (_register) {
      _daftar(email, password);
    } else {
      _run(() => _auth.login(email, password));
    }
  }

  Future<void> _daftar(String email, String password) async {
    setState(() => _loading = true);
    try {
      await _auth.register(_name.text.trim(), email, password);
      // Sesuai alur desain: setelah daftar, kembali ke tab Masuk.
      await _auth.logout();
      if (!mounted) return;
      _password.clear();
      setState(() => _register = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pendaftaran berhasil. Silakan masuk.')),
      );
    } on FirebaseAuthException catch (e) {
      _showError(_pesanErrorFirebase(e));
    } catch (e) {
      _showError(_pesanError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _forgot() async {
    try {
      await _auth.resetPassword(_email.text.trim());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cek email untuk reset kata sandi.')),
      );
    } catch (_) {
      _showError('Isi email yang benar terlebih dahulu.');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (dialog) => AlertDialog(
        backgroundColor: Colors.white,
        icon: const Icon(Icons.error, color: danger),
        title: const Text('Autentikasi Gagal'),
        content: Text(message, textAlign: TextAlign.center),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.pop(dialog);
                    setState(() => _register = true);
                  },
                  child: const Text('Daftar Baru'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: danger),
                  onPressed: () => Navigator.pop(dialog),
                  child: const Text('Coba Lagi'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController c, {
    bool obscure = false,
    Widget? suffix,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextField(
            controller: c,
            obscureText: obscure,
            decoration: InputDecoration(suffixIcon: suffix),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Masuk ke NusaMart',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              'Pilih akun untuk lanjut belanja',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: false, label: Text('Masuk')),
              ButtonSegment(value: true, label: Text('Daftar Baru')),
            ],
            selected: {_register},
            onSelectionChanged: (v) => setState(() => _register = v.first),
          ),
          const SizedBox(height: 20),
          if (_register) _field('Nama Lengkap', _name),
          _field('Email', _email),
          _field(
            'Kata Sandi',
            _password,
            obscure: _hidden,
            suffix: TextButton(
              onPressed: () => setState(() => _hidden = !_hidden),
              child: Text(_hidden ? 'Tampilkan' : 'Sembunyikan'),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _forgot,
              child: const Text('Lupa kata sandi?'),
            ),
          ),
          FilledButton(
            onPressed: _loading ? null : _submit,
            child: Text(
              _register ? 'Daftar dengan Email' : 'Masuk dengan Email',
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Row(
              children: [
                Expanded(child: Divider()),
                Text('  atau lanjutkan  '),
                Expanded(child: Divider()),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: _loading ? null : () => _run(_auth.loginWithGoogle),
            child: const Text('Masuk dengan Google Sign-In'),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: tealSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Alur Token & Role Otomatis',
                  style: TextStyle(color: teal, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Firebase ID Token diverifikasi REST API untuk '
                  'menentukan Beranda Pelanggan atau Admin.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
