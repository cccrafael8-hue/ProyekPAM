import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/theme.dart';
import '../../shared/widgets/admin_shell.dart';
import 'app_user.dart';
import 'auth_service.dart';
import 'email_verification_page.dart';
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
  void initState() {
    super.initState();
    _name.addListener(_onInputChanged);
    _email.addListener(_onInputChanged);
    _password.addListener(_onInputChanged);
  }

  void _onInputChanged() => setState(() {});

  bool get _canSubmit {
    final hasEmail = _email.text.trim().isNotEmpty;
    final hasPassword = _password.text.isNotEmpty;
    final hasName = !_register || _name.text.trim().isNotEmpty;
    return hasEmail && hasPassword && hasName && !_loading;
  }

  @override
  void dispose() {
    _name.removeListener(_onInputChanged);
    _email.removeListener(_onInputChanged);
    _password.removeListener(_onInputChanged);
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
    } on EmailNotVerifiedException catch (e) {
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => EmailVerificationPage(
            email: e.email,
            authService: _auth,
          ),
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
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => EmailVerificationPage(
            email: email,
            authService: _auth,
          ),
        ),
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

  InputDecoration _underlineDecoration({
    required IconData icon,
    required String hint,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 15),
      prefixIcon: Icon(icon, color: const Color(0xFF6B7280), size: 22),
      prefixIconConstraints: const BoxConstraints(minWidth: 42, minHeight: 42),
      suffixIcon: suffix,
      filled: false,
      contentPadding: const EdgeInsets.symmetric(vertical: 14),
      enabledBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: Color(0xFFE5E7EB), width: 1.2),
      ),
      focusedBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: teal, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 64),
                    Text(
                      _register ? 'Daftar Akun' : 'NusaMart',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: teal,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _register
                          ? 'Buat akun baru untuk mulai berbelanja'
                          : 'Masuk untuk melanjutkan belanja',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                    const SizedBox(height: 44),
                    if (_register) ...[
                      TextField(
                        controller: _name,
                        textInputAction: TextInputAction.next,
                        decoration: _underlineDecoration(
                          icon: Icons.badge_outlined,
                          hint: 'Nama Lengkap',
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    TextField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: _underlineDecoration(
                        icon: Icons.person_outline_rounded,
                        hint: 'Email',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _password,
                      obscureText: _hidden,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) {
                        if (_canSubmit) _submit();
                      },
                      decoration: _underlineDecoration(
                        icon: Icons.lock_outline_rounded,
                        hint: 'Password',
                        suffix: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: () =>
                                  setState(() => _hidden = !_hidden),
                              icon: Icon(
                                _hidden
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: const Color(0xFF6B7280),
                                size: 20,
                              ),
                              splashRadius: 18,
                            ),
                            if (!_register) ...[
                              Container(
                                width: 1,
                                height: 18,
                                color: const Color(0xFFD1D5DB),
                              ),
                              TextButton(
                                onPressed: _loading ? null : _forgot,
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: const Text(
                                  'Lupa?',
                                  style: TextStyle(
                                    color: Color(0xFF2563EB),
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      height: 48,
                      child: FilledButton(
                        onPressed: _canSubmit ? _submit : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: teal,
                          disabledBackgroundColor: const Color(0xFFE5E7EB),
                          foregroundColor: Colors.white,
                          disabledForegroundColor: const Color(0xFF9CA3AF),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        child: _loading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                _register ? 'Daftar' : 'Log In',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Row(
                        children: [
                          Expanded(
                            child: Divider(
                              color: Color(0xFFE5E7EB),
                              thickness: 1,
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 14),
                            child: Text(
                              'ATAU',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF6B7280),
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Divider(
                              color: Color(0xFFE5E7EB),
                              thickness: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        onPressed: _loading
                            ? null
                            : () => _run(_auth.loginWithGoogle),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF1F2937),
                          side: const BorderSide(color: Color(0xFFD1D5DB)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                        ),
                        child: Row(
                          children: [
                            const SizedBox(
                              width: 22,
                              height: 22,
                              child: CustomPaint(painter: _GoogleLogoPainter()),
                            ),
                            Expanded(
                              child: Text(
                                _register
                                    ? 'Daftar dengan Google'
                                    : 'Log In dengan Google',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF1F2937),
                                ),
                              ),
                            ),
                            const SizedBox(width: 22),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                    Padding(
                      padding: const EdgeInsets.only(top: 24, bottom: 20),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _register
                                ? 'Sudah punya akun? '
                                : 'Belum punya akun? ',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF4B5563),
                            ),
                          ),
                          GestureDetector(
                            onTap: _loading
                                ? null
                                : () => setState(() => _register = !_register),
                            child: Text(
                              _register ? 'Log In' : 'Daftar',
                              style: const TextStyle(
                                fontSize: 14,
                                color: Color(0xFF2563EB),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  const _GoogleLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final stroke = s * 0.19;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      s - stroke,
      s - stroke,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    // Merah (atas)
    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, -2.55, 1.9, false, paint);
    // Kuning (kiri)
    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, 2.55, 1.18, false, paint);
    // Hijau (bawah)
    paint.color = const Color(0xFF34A853);
    canvas.drawArc(rect, 0.85, 1.7, false, paint);
    // Biru (kanan)
    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -0.1, 0.95, false, paint);

    // Palang horizontal biru
    canvas.drawLine(
      Offset(s * 0.5, s * 0.5),
      Offset(s * 0.94, s * 0.5),
      Paint()
        ..color = const Color(0xFF4285F4)
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.butt,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
