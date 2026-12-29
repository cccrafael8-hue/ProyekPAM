// F05 - Katalog & Pencarian Produk (Wesly)
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';

import '../../common.dart';
import '../../f07_keranjang.dart';
import '../products/pages/product_detail_page.dart';

dynamic unwrapData(dynamic res) =>
    (res is Map && res.containsKey('data')) ? res['data'] : res;

class CatalogItem {
  const CatalogItem({
    required this.id,
    required this.name,
    required this.price,
    required this.stock,
    this.imageUrl,
    this.categoryName,
    this.ratingAvg = 0,
    this.ratingCount = 0,
    this.soldCount = 0,
  });
  final int id;
  final String name;
  final num price;
  final int stock;
  final String? imageUrl;
  final String? categoryName;
  final double ratingAvg;
  final int ratingCount;
  final int soldCount;

  factory CatalogItem.fromJson(Map<String, dynamic> j) => CatalogItem(
    id: (j['id'] as num?)?.toInt() ?? 0,
    name: j['name']?.toString() ?? '',
    price: j['price'] as num? ?? 0,
    stock: (j['stock'] as num?)?.toInt() ?? 0,
    imageUrl: j['image_url']?.toString(),
    categoryName: (j['category'] as Map?)?['name']?.toString(),
    ratingAvg: (j['rating_avg'] as num?)?.toDouble() ?? 0,
    ratingCount: (j['rating_count'] as num?)?.toInt() ?? 0,
    soldCount: (j['sold_count'] as num?)?.toInt() ?? 0,
  );
}

class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key});
  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  Timer? _debounce;
  List<CatalogItem> _items = [];
  List<Map<String, dynamic>> _categories = [];
  int? _categoryId;
  String _sort = 'terbaru';
  num? _minPrice, _maxPrice;
  int _page = 1, _lastPage = 1;
  bool _loading = true, _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 300) {
        _loadMore();
      }
    });
    _loadCategories();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final data = unwrapData(await api('GET', 'categories'));
      if (mounted && data is List) {
        setState(
          () => _categories = data
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList(),
        );
      }
    } catch (_) {}
  }

  String _query(int page) {
    final q = <String, String>{
      'page': '$page',
      'per_page': '20',
      'sort': _sort,
      if (_search.text.trim().isNotEmpty) 'search': _search.text.trim(),
      if (_categoryId != null) 'category_id': '$_categoryId',
      if (_minPrice != null) 'min_price': '${_minPrice!.toInt()}',
      if (_maxPrice != null) 'max_price': '${_maxPrice!.toInt()}',
    };
    return 'catalog?${Uri(queryParameters: q).query}';
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _page = 1;
    });
    try {
      final res = await api('GET', _query(1));
      final data = unwrapData(res);
      final meta = res is Map ? res['meta'] : null;
      if (!mounted) return;
      setState(() {
        _items = (data as List)
            .map((e) => CatalogItem.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        _lastPage = (meta?['last_page'] as num?)?.toInt() ?? 1;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = '$e';
        });
      }
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || _page >= _lastPage) return;
    setState(() => _loadingMore = true);
    try {
      final res = await api('GET', _query(_page + 1));
      final data = unwrapData(res) as List;
      if (!mounted) return;
      setState(() {
        _page++;
        _items.addAll(
          data.map((e) => CatalogItem.fromJson(Map<String, dynamic>.from(e))),
        );
        _loadingMore = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  void _reset() {
    _search.clear();
    setState(() {
      _categoryId = null;
      _sort = 'terbaru';
      _minPrice = null;
      _maxPrice = null;
    });
    _load();
  }

  Future<void> _addToCart(dynamic product, int qty) async {
    try {
      final db = await cartDb();
      final rows = await db.query(
        'cart',
        where: 'product_id = ?',
        whereArgs: [product.id],
        limit: 1,
      );
      final existing = rows.isEmpty ? 0 : (rows.first['qty'] as num).toInt();
      final total = existing + qty;
      if (total > product.stock) {
        if (mounted) toast(context, 'Stok hanya ${product.stock}', orange);
        return;
      }
      await db.insert('cart', {
        'product_id': product.id,
        'name': product.name,
        'price': product.price.toInt(),
        'stock': product.stock,
        'qty': total,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      if (mounted) toast(context, 'Berhasil ditambahkan ke keranjang', green);
    } catch (e) {
      if (mounted) toast(context, e);
    }
  }

  Future<void> _filterSheet() async {
    var sort = _sort;
    final minC = TextEditingController(
      text: _minPrice?.toInt().toString() ?? '',
    );
    final maxC = TextEditingController(
      text: _maxPrice?.toInt().toString() ?? '',
    );
    final applied = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (c) => StatefulBuilder(
        builder: (c, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            20 + MediaQuery.of(c).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Filter & Urutkan',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setSheet(() {
                      sort = 'terbaru';
                      minC.clear();
                      maxC.clear();
                    }),
                    child: const Text('Reset'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final s in ['terbaru', 'termurah', 'terlaris'])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(s[0].toUpperCase() + s.substring(1)),
                        selected: sort == s,
                        selectedColor: teal,
                        labelStyle: TextStyle(
                          color: sort == s ? Colors.white : Colors.black87,
                        ),
                        onSelected: (_) => setSheet(() => sort = s),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: minC,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Harga Minimum',
                        prefixText: 'Rp ',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: maxC,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Harga Maksimum',
                        prefixText: 'Rp ',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: teal),
                  onPressed: () => Navigator.pop(c, true),
                  child: const Text('Terapkan Filter'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (applied == true) {
      setState(() {
        _sort = sort;
        _minPrice = num.tryParse(minC.text);
        _maxPrice = num.tryParse(maxC.text);
      });
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F8),
      appBar: const Header('NusaMart', 'Belanja kebutuhan harian'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _search,
                    onChanged: (_) {
                      _debounce?.cancel();
                      _debounce = Timer(
                        const Duration(milliseconds: 500),
                        _load,
                      );
                    },
                    onSubmitted: (_) => _load(),
                    decoration: InputDecoration(
                      hintText: 'Cari produk...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  style: IconButton.styleFrom(backgroundColor: teal),
                  onPressed: _filterSheet,
                  icon: const Icon(Icons.tune),
                  tooltip: 'Filter',
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: teal,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Koleksi Pilihan Minggu Ini',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Produk segar dan kebutuhan dapur pilihan untukmu',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              children: [
                _chip('Semua', _categoryId == null, () {
                  setState(() => _categoryId = null);
                  _load();
                }),
                for (final cat in _categories)
                  _chip('${cat['name']}', _categoryId == cat['id'], () {
                    setState(() => _categoryId = (cat['id'] as num).toInt());
                    _load();
                  }),
              ],
            ),
          ),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: teal,
      labelStyle: TextStyle(color: selected ? Colors.white : Colors.black87),
      onSelected: (_) => onTap(),
    ),
  );

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 48, color: Colors.black38),
            const SizedBox(height: 12),
            Text(_error!),
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: teal),
              onPressed: _load,
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }
    if (_items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off, size: 56, color: Colors.black38),
            const SizedBox(height: 12),
            const Text(
              'Produk Tidak Ditemukan',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text('Coba ubah kata kunci atau filter pencarianmu.'),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: teal),
              onPressed: _reset,
              child: const Text('Reset Filter Pencarian'),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: GridView.builder(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.68,
        ),
        itemCount: _items.length + (_loadingMore ? 1 : 0),
        itemBuilder: (c, i) {
          if (i >= _items.length) {
            return const Center(child: CircularProgressIndicator());
          }
          final item = _items[i];
          return InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ProductDetailPage(
                  productId: item.id,
                  onAddToCart: _addToCart,
                ),
              ),
            ),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(16),
                            ),
                            child:
                                item.imageUrl != null &&
                                    item.imageUrl!.isNotEmpty
                                ? Image.network(
                                    item.imageUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => _placeholder(),
                                  )
                                : _placeholder(),
                          ),
                        ),
                        if (item.stock <= 0)
                          const Positioned(
                            top: 8,
                            left: 8,
                            child: Chip(
                              label: Text(
                                'Stok Habis',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                ),
                              ),
                              backgroundColor: red,
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          rupiah(item.price),
                          style: const TextStyle(
                            color: teal,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              Icons.star,
                              size: 14,
                              color: Colors.amber,
                            ),
                            Text(
                              ' ${item.ratingAvg.toStringAsFixed(1)} (${item.ratingCount})',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                        Text(
                          'Terjual ${item.soldCount}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _placeholder() => Container(
    color: const Color(0xFFE6F4F1),
    child: const Icon(Icons.image_outlined, size: 40, color: teal),
  );
}
