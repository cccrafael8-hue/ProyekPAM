// F07 - Kelola Keranjang Belanja (disimpan di SQLite)
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'common.dart';
import 'features/checkout/models/checkout_model.dart';
import 'features/checkout/pages/checkout_page.dart';
import 'f09_pembayaran.dart';

Database? _db;

Future<Database> cartDb() async => _db ??= await openDatabase(
      p.join(await getDatabasesPath(), 'nusamart.db'),
      version: 1,
      onCreate: (db, v) => db.execute(
          'CREATE TABLE cart(product_id INTEGER PRIMARY KEY, name TEXT, price INTEGER, stock INTEGER, qty INTEGER)'),
    );

class CartPage extends StatefulWidget {
  const CartPage({
    super.key,
    required this.onOrdered,
    this.onBrowseCatalog,
  });
  final VoidCallback onOrdered;
  final VoidCallback? onBrowseCatalog;
  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  List<Map<String, dynamic>> cart = [];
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
      final res = await api('GET', 'products');
      final List data = res is List
          ? res
          : (res is Map && res['data'] is List ? res['data'] as List : []);
      // samakan harga dan stok keranjang dengan server
      final db = await cartDb();
      for (final pr in data) {
        await db.update('cart', {'price': pr['price'], 'stock': pr['stock']},
            where: 'product_id = ?', whereArgs: [pr['id']]);
      }
      await loadCart();
    } catch (_) {
      // tetap gunakan data SQLite lokal saat offline
    }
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

  // Lanjut ke halaman Checkout Pesanan lengkap (F08) -> Pembayaran (F09).
  Future<void> checkout() async {
    final items = cart
        .map(
          (c) => CheckoutCartItemInput(
            productId: (c['product_id'] as num).toInt(),
            productName: c['name']?.toString() ?? '-',
            qty: (c['qty'] as num).toInt(),
            clientPrice: (c['price'] as num).toDouble(),
            weightGrams: 500,
          ),
        )
        .toList();

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (checkoutCtx) => CheckoutPage(
          cartItems: items,
          startInPreviewMode: false,
          onBackToCart: () => Navigator.pop(checkoutCtx),
          onOrderCreated: (order) async {
            await (await cartDb()).delete('cart');
            await loadCart();
            if (!checkoutCtx.mounted) return;
            Navigator.pushReplacement(
              checkoutCtx,
              MaterialPageRoute(
                builder: (_) => PaymentPage(orderId: order.id),
              ),
            );
            widget.onOrdered();
          },
        ),
      ),
    );
    if (mounted) await loadCart();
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
      body: RefreshIndicator(
        onRefresh: load,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          if (cart.isEmpty)
            Box(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: Column(
                  children: [
                    const Icon(
                      Icons.shopping_cart_outlined,
                      size: 52,
                      color: Colors.black38,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Keranjang Masih Kosong',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Tambahkan produk favoritmu dari katalog untuk mulai berbelanja.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54),
                    ),
                    if (widget.onBrowseCatalog != null) ...[
                      const SizedBox(height: 14),
                      FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: teal),
                        onPressed: widget.onBrowseCatalog,
                        child: const Text('Mulai Belanja'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          for (final c in cart) cartItem(c),
        ]),
      ),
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
