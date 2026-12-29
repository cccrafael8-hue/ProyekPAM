// F02 - Kelola Profil & Alamat (Wesly)
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../../common.dart';
import '../../f13_notifikasi.dart' show Push;
import '../auth/auth_service.dart';
import '../auth/login_page.dart';
import '../catalog/catalog_page.dart' show unwrapData;
import '../invoice/invoice_page.dart';
import 'address_pages.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  String? _photoUrl;
  String _email = '';
  int _addressCount = 0;
  bool _loading = true, _saving = false, _saved = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final profile = unwrapData(await api('GET', 'profile'));
      final addresses = unwrapData(await api('GET', 'addresses'));
      if (!mounted) return;
      setState(() {
        _name.text = profile['name']?.toString() ?? '';
        _phone.text = profile['phone']?.toString() ?? '';
        _photoUrl = profile['photo_url']?.toString();
        _email =
            profile['email']?.toString() ??
            AuthService.currentUser?.email ??
            '';
        _addressCount = addresses is List ? addresses.length : 0;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = '$e';
          _name.text = AuthService.currentUser?.name ?? '';
          _email = AuthService.currentUser?.email ?? '';
          _photoUrl = AuthService.currentUser?.photoUrl;
        });
      }
    }
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) return toast(context, 'Nama wajib diisi');
    setState(() {
      _saving = true;
      _saved = false;
    });
    try {
      final profile = unwrapData(
        await api('PUT', 'profile', {
          'name': _name.text.trim(),
          'phone': _phone.text.trim(),
          'photo_url': _photoUrl,
        }),
      );
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saved = true;
        _photoUrl = profile['photo_url']?.toString() ?? _photoUrl;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        toast(context, e);
      }
    }
  }

  Future<void> _changePhoto() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    try {
      final req = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/profile/photo'),
      )..files.add(await http.MultipartFile.fromPath('photo', picked.path));
      final profile = unwrapData(await send(req));
      if (!mounted) return;
      setState(() => _photoUrl = profile['photo_url']?.toString());
      toast(context, 'Foto profil berhasil diperbarui', green);
    } catch (e) {
      if (mounted) toast(context, e);
    }
  }

  Future<void> _latestInvoice() async {
    try {
      final order = unwrapData(await api('GET', 'orders/latest'));
      if (!mounted) return;
      final id = order is Map ? (order['id'] as num?)?.toInt() : null;
      if (id == null) {
        toast(context, 'Belum ada pesanan', orange);
        return;
      }
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => InvoicePage(orderId: id)),
      );
    } catch (e) {
      if (mounted) toast(context, 'Belum ada pesanan', orange);
    }
  }

  Future<void> _logout() async {
    await Push.forget();
    await AuthService().logout();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
  }

  String get _initials {
    final parts = _name.text.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'P';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F8),
      appBar: const Header('Akun & Profil', 'Kelola data diri dan alamat'),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_error != null) ...[
                    Box(
                      color: const Color(0xFFFEE2E2),
                      child: Text(_error!, style: const TextStyle(color: red)),
                    ),
                  ],
                  if (_saved)
                    const Box(
                      color: Color(0xFFD1FAE5),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle, color: green),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Profil berhasil diperbarui via API',
                              style: TextStyle(color: green),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Box(
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 40,
                          backgroundColor: const Color(0xFFE6F4F1),
                          foregroundImage:
                              _photoUrl != null && _photoUrl!.isNotEmpty
                              ? NetworkImage(_photoUrl!)
                              : null,
                          child: Text(
                            _initials,
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: teal,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _name.text.isEmpty ? 'Pelanggan' : _name.text,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          _email,
                          style: const TextStyle(color: Colors.black54),
                        ),
                        TextButton.icon(
                          onPressed: _changePhoto,
                          icon: const Icon(Icons.photo_camera_outlined),
                          label: const Text('Ubah Foto'),
                        ),
                      ],
                    ),
                  ),
                  Box(
                    child: Column(
                      children: [
                        TextField(
                          controller: _name,
                          decoration: const InputDecoration(
                            labelText: 'Nama Lengkap',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _phone,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Nomor Telepon',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: teal,
                            ),
                            onPressed: _saving ? null : _save,
                            child: Text(_saving ? 'Menyimpan...' : 'Simpan'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Box(
                    child: Column(
                      children: [
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.location_on_outlined,
                            color: teal,
                          ),
                          title: Text(
                            'Daftar Alamat Pengiriman ($_addressCount)',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const AddressListPage(),
                              ),
                            );
                            _load();
                          },
                        ),
                        const Divider(),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.receipt_long_outlined,
                            color: teal,
                          ),
                          title: const Text('Invoice Pesanan Terakhir'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: _latestInvoice,
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: red),
                    onPressed: _logout,
                    icon: const Icon(Icons.logout),
                    label: const Text('Keluar'),
                  ),
                ],
              ),
            ),
    );
  }
}
