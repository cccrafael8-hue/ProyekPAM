// Warna, pengantar API, dan widget yang dipakai bersama
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'core/constants/api_constants.dart';
import 'features/auth/auth_service.dart';

// Alamat server diatur di core/constants/api_constants.dart
const baseUrl = ApiConstants.baseUrl;

const teal = Color(0xFF0F766E);
const indigo = Color(0xFF4338CA);
const red = Color(0xFFB91C1C);
const orange = Color(0xFFB45309);
const green = Color(0xFF15803D);

Future<dynamic> api(String method, String path, [Map<String, dynamic>? body]) {
  final req = http.Request(method, Uri.parse('$baseUrl/$path'));
  if (body != null) {
    req.headers['Content-Type'] = 'application/json';
    req.body = jsonEncode(body);
  }
  return send(req);
}

Future<dynamic> send(http.BaseRequest req) async {
  req.headers['Accept'] = 'application/json';
  final token = AuthService.apiToken; // token dari login (F01)
  if (token != null) req.headers['Authorization'] = 'Bearer $token';
  http.Response res;
  try {
    res = await http.Response.fromStream(
        await req.send().timeout(const Duration(seconds: 30)));
  } catch (_) {
    throw 'Tidak bisa terhubung ke server';
  }
  dynamic data;
  try {
    data = jsonDecode(res.body);
  } catch (_) {
    throw 'Server bermasalah (${res.statusCode})';
  }
  if (res.statusCode >= 400) throw data['message'] ?? 'Gagal';
  return data;
}

String rupiah(num value) =>
    'Rp ${value.toInt().toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]}.')}';

void toast(BuildContext context, Object message, [Color color = red]) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text('$message'),
    backgroundColor: color,
    behavior: SnackBarBehavior.floating,
  ));
}

// Pop-up sesuai desain. Hasil true jika tombol utama ditekan.
Future<bool> popup(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
  Color color = teal,
  String? cancel,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      icon: Icon(Icons.circle, color: color),
      title: Text(title, textAlign: TextAlign.center),
      content: Text(message, textAlign: TextAlign.center),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        if (cancel != null)
          OutlinedButton(
              onPressed: () => Navigator.pop(c, false), child: Text(cancel)),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: color),
          onPressed: () => Navigator.pop(c, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return result ?? false;
}

class Box extends StatelessWidget {
  const Box({super.key, required this.child, this.color = Colors.white});
  final Widget child;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: child,
      );
}

class Header extends StatelessWidget implements PreferredSizeWidget {
  const Header(this.title, this.subtitle, {super.key, this.action});
  final String title, subtitle;
  final Widget? action;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) => AppBar(
        backgroundColor: Colors.white,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          Text(subtitle,
              style: const TextStyle(fontSize: 12, color: Colors.black54)),
        ]),
        actions: [?action, const SizedBox(width: 8)],
      );
}
