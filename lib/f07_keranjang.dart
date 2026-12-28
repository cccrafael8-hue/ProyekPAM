// F07 - Kelola Keranjang Belanja (disimpan di SQLite)
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'common.dart';

Database? _db;

Future<Database> cartDb() async => _db ??= await openDatabase(
      p.join(await getDatabasesPath(), 'nusamart.db'),
      version: 1,
      onCreate: (db, v) => db.execute(
          'CREATE TABLE cart(product_id INTEGER PRIMARY KEY, name TEXT, price INTEGER, stock INTEGER, qty INTEGER)'),
    );

class CartPage extends StatefulWidget {
  const CartPage({super.key, required this.onOrdered});
  final VoidCallback onOrdered;
  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  List<Map<String, dynamic>> cart = [];
  List products = [];
  bool busy = false;

  int get count => cart.fold(0, (sum, c) => sum + (c['qty'] as int));
  int get subtotal => cart.fold(
      0, (sum, c) => sum + (c['price'] as int) * (c['qty'] as int));

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> loadCart() async {
    final rows = await (await cartDb()).query('cart');
    if (mounted) setState(() => cart = rows);
  }

  Future<void> load() async {
    await loadCart(); // tetap tampil walau server mati
    try {
      final List data = await api('GET', 'products');
      // samakan harga dan stok keranjang dengan server
      final db = await cartDb();
      for (final pr in data) {
        await db.update('cart', {'price': pr['price'], 'stock': pr['stock']},
            where: 'product_id = ?', whereArgs: [pr['id']]);
      }
      if (mounted) setState(() => products = data);
      await loadCart();
    } catch (e) {
      if (mounted) toast(context, e);
    }
  }

  Future<void> add(Map product) async {
    final found = cart.where((c) => c['product_id'] == product['id']);
    final qty = (found.isEmpty ? 0 : found.first['qty'] as int) + 1;
    if (qty > product['stock']) {
      return toast(context, 'Stok hanya ${product['stock']}', orange);
    }
    await (await cartDb()).insert(
        'cart',
        {
          'product_id': product['id'],
          'name': product['name'],
          'price': product['price'],
          'stock': product['stock'],
          'qty': qty,
        },
        conflictAlgorithm: ConflictAlgorithm.replace);
    await loadCart();
    if (mounted) toast(context, 'Berhasil ditambahkan ke keranjang', green);
  }

  Future<void> change(Map item, int qty) async {
    if (qty < 1) return remove(item);
    await (await cartDb()).update('cart', {'qty': qty},
        where: 'product_id = ?', whereArgs: [item['product_id']]);
    await loadCart();
  }

  Future<void> remove(Map item) async {
    final yes = await popup(context,
        title: 'Hapus Item dari Keranjang?',
        message:
            '${item['name']} akan dihapus dari penyimpanan lokal dan subtotal dihitung ulang.',
        action: 'Ya, Hapus',
        cancel: 'Batal',
        color: red);
    if (!yes) return;
    await (await cartDb()).delete('cart',
        where: 'product_id = ?', whereArgs: [item['product_id']]);
    await loadCart();
  }

  // Sementara. Halaman Checkout lengkap adalah F08 (bagian teman).
  Future<void> checkout() async {
    final yes = await popup(context,
        title: 'Buat Pesanan?',
        message:
            'Subtotal ${rupiah(subtotal)}\nOngkir JNE ${rupiah(18000)}\nTotal ${rupiah(subtotal + 18000)}',
        action: 'Buat Pesanan',
        cancel: 'Batal');
    if (!yes) return;
    setState(() => busy = true);
    try {
      await api('POST', 'orders', {
        'items': [
          for (final c in cart)
            {'product_id': c['product_id'], 'qty': c['qty']}
        ]
      });
      await (await cartDb()).delete('cart');
      widget.onOrdered();
    } catch (e) {
      if (mounted) toast(context, e);
    }
    if (mounted) setState(() => busy = false);
  }

  Widget cartItem(Map c) {
    final int qty = c['qty'], stock = c['stock'];
    return Box(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(c['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
        Text(rupiah(c['price']),
            style: const TextStyle(color: teal, fontWeight: FontWeight.bold)),
        Text(
          qty > stock
              ? 'Melebihi stok tersedia ($stock)'
              : qty == stock
                  ? 'Qty di batas stok tersedia ($stock)'
                  : 'Maks. stok: $stock',
          style: TextStyle(
              fontSize: 12, color: qty >= stock ? orange : Colors.black54),
        ),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          IconButton(
              onPressed: () => remove(c),
              icon: const Icon(Icons.delete_outline, color: red)),
          IconButton(
              onPressed: () => change(c, qty - 1),
              icon: const Icon(Icons.remove)),
          Text('$qty'),
          IconButton(
              onPressed: qty < stock ? () => change(c, qty + 1) : null,
              icon: const Icon(Icons.add)),
        ]),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final valid = cart.every((c) => (c['qty'] as int) <= (c['stock'] as int));
    return Scaffold(
      appBar: Header('Keranjang Belanja', 'Tersimpan lokal (SQLite)',
          action: Text('${cart.length} Item',
              style: const TextStyle(color: teal))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (cart.isEmpty) const Box(child: Text('Keranjang masih kosong')),
        for (final c in cart) cartItem(c),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Text('Tambah produk (contoh, katalog asli F05)',
              style: TextStyle(fontWeight: FontWeight.bold)),
        ),
        for (final pr in products)
          Box(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(pr['name']),
              subtitle: Text(pr['stock'] > 0
                  ? '${rupiah(pr['price'])} • stok ${pr['stock']}'
                  : 'Stok Habis'),
              trailing: IconButton(
                onPressed: pr['stock'] > 0 ? () => add(pr) : null,
                icon: const Icon(Icons.add_shopping_cart, color: teal),
              ),
            ),
          ),
      ]),
      bottomNavigationBar: Container(
        color: Colors.white,
        padding: const EdgeInsets.all(16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Subtotal ($count barang)'),
            Text(rupiah(subtotal),
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: cart.isEmpty || busy || !valid ? null : checkout,
              child: const Text('Lanjut ke Checkout'),
            ),
          ),
        ]),
      ),
    );
  }
}
