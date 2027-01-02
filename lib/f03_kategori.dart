// F03 - Kelola Kategori Produk (Admin)
import 'package:flutter/material.dart';

import 'common.dart';
import 'features/auth/auth_service.dart';
import 'features/auth/login_page.dart';

class CategoryPage extends StatefulWidget {
  const CategoryPage({super.key});
  @override
  State<CategoryPage> createState() => _CategoryPageState();
}

class _CategoryPageState extends State<CategoryPage> {
  List items = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final data = await api('GET', 'admin/categories');
      if (mounted) setState(() => items = data['data']);
    } catch (e) {
      if (mounted) toast(context, e);
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> form([Map? old]) async {
    var name = (old?['name'] ?? '') as String;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(old == null ? 'Tambah Kategori' : 'Ubah Kategori'),
        content: TextFormField(
          initialValue: name,
          autofocus: true,
          maxLength: 50,
          decoration: const InputDecoration(labelText: 'Nama kategori'),
          onChanged: (v) => name = v,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Simpan')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await api(old == null ? 'POST' : 'PUT',
          old == null ? 'admin/categories' : 'admin/categories/${old['id']}', {'name': name});
      await load();
    } catch (e) {
      if (mounted) toast(context, e);
    }
  }

  Future<void> remove(Map category) async {
    final yes = await popup(context,
        title: 'Hapus Kategori?',
        message: "Kategori '${category['name']}' akan dihapus.",
        action: 'Hapus',
        cancel: 'Batal',
        color: red);
    if (!yes) return;
    try {
      await api('DELETE', 'admin/categories/${category['id']}');
      await load();
    } catch (e) {
      if (!mounted) return;
      await popup(context,
          title: 'Hapus Kategori Ditolak',
          message: '$e',
          action: 'Mengerti',
          color: orange);
    }
  }

  Future<void> logout() async {
    await AuthService().logout();
    if (!mounted) return;
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => const LoginPage()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: Header(
        'Kelola Kategori',
        'Tampil di filter katalog',
        action: Row(mainAxisSize: MainAxisSize.min, children: [
          TextButton(
            onPressed: form,
            child: const Text('+ Tambah', style: TextStyle(color: indigo)),
          ),
          IconButton(
            onPressed: logout,
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
          ),
        ]),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: load,
              child: ListView(padding: const EdgeInsets.all(16), children: [
                if (items.isEmpty)
                  Box(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 28),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.category_outlined,
                            size: 52,
                            color: Colors.black38,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Belum Ada Kategori',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Tambahkan kategori produk agar tampil di filter katalog pelanggan.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.black54),
                          ),
                          const SizedBox(height: 14),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: indigo,
                            ),
                            onPressed: form,
                            icon: const Icon(Icons.add),
                            label: const Text('Tambah Kategori'),
                          ),
                        ],
                      ),
                    ),
                  ),
                for (final c in items)
                  Box(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(c['name'],
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('${c['products_count']} produk aktif'),
                      onTap: () => form(c),
                      trailing: OutlinedButton(
                        onPressed: () => remove(c),
                        child:
                            const Text('Hapus', style: TextStyle(color: red)),
                      ),
                    ),
                  ),
              ]),
            ),
    );
  }
}
