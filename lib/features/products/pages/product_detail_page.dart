import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/format_currency.dart';
import '../../reviews/models/review_model.dart';
import '../models/product_detail_model.dart';
import '../services/product_detail_service.dart';

/// Halaman Detail Produk (F06).
///
/// Dipanggil dari katalog (F05, bagian teman), contoh:
/// `ProductDetailPage(productId: product.id, onAddToCart: (p, qty) {...})`.
/// Bila [onAddToCart] null, tombol keranjang hanya menampilkan SnackBar;
/// penyimpanan keranjang SQLite (F07) bukan bagian halaman ini.
class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({
    super.key,
    required this.productId,
    this.onAddToCart,
    this.service,
  });

  final int productId;
  final void Function(ProductDetailModel product, int qty)? onAddToCart;

  /// Opsional, untuk pengujian.
  final ProductDetailService? service;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  late final ProductDetailService _service =
      widget.service ?? ProductDetailService();
  final PageController _pageController = PageController();

  ProductDetailModel? _product;
  bool _loading = true;
  String? _error;
  int _qty = 1;
  int _galleryIndex = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final product = await _service.getProductDetail(widget.productId);
      if (!mounted) return;
      setState(() {
        _product = product;
        _qty = product.stock > 0 ? 1 : 0;
        _galleryIndex = 0;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  void _addToCart() {
    final product = _product;
    if (product == null || product.isOutOfStock) return;
    if (widget.onAddToCart != null) {
      widget.onAddToCart!(product, _qty);
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Produk ditambahkan ke keranjang')),
    );
  }

  Future<void> _showAllReviews() async {
    final product = _product;
    if (product == null) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _AllReviewsSheet(
        productId: product.id,
        service: _service,
        initialReviews: product.reviews,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        title: const Text(
          'Detail Produk',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Chip(
              label: const Text('Keranjang'),
              backgroundColor: AppColors.primarySoft,
              side: BorderSide.none,
              labelStyle: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: _product == null ? null : _buildBottomBar(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null || _product == null) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.dangerSoft,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Gagal Memuat Detail Produk',
                style: TextStyle(
                  color: AppColors.danger,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                _error ?? 'Koneksi terputus atau server tidak merespons.',
                style: const TextStyle(color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _load,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.danger,
                ),
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final product = _product!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        _buildGallery(product),
        const SizedBox(height: 16),
        Row(
          children: [
            if (product.categoryName != null &&
                product.categoryName!.isNotEmpty) ...[
              _chip(
                product.categoryName!,
                AppColors.primarySoft,
                AppColors.primary,
              ),
              const SizedBox(width: 8),
            ],
            _chip(
              product.isOutOfStock
                  ? 'Stok Habis (0)'
                  : 'Stok: ${product.stock}',
              product.isOutOfStock
                  ? AppColors.dangerSoft
                  : AppColors.successSoft,
              product.isOutOfStock ? AppColors.danger : AppColors.success,
            ),
            const Spacer(),
            Text(
              'Berat: ${product.weightGrams}g',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          product.name,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          formatRupiah(product.price),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Icon(Icons.star, size: 16, color: AppColors.warningIcon),
            const SizedBox(width: 4),
            Text(
              '${product.ratingAvg.toStringAsFixed(1)} • '
              '${product.ratingCount} ulasan dari pesanan selesai',
              style: const TextStyle(
                color: AppColors.warning,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        if (product.soldCount > 0) ...[
          const SizedBox(height: 4),
          Text(
            'Terjual ${product.soldCount}',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ],
        if (product.description != null &&
            product.description!.trim().isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text(
            'Deskripsi',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 6),
          Text(
            product.description!,
            style: const TextStyle(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
        ],
        const SizedBox(height: 20),
        _buildLatestReviews(product),
      ],
    );
  }

  Widget _buildGallery(ProductDetailModel product) {
    final urls = product.galleryUrls;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (urls.isEmpty)
              Container(
                color: AppColors.primarySoft,
                child: const Icon(
                  Icons.image_outlined,
                  size: 72,
                  color: AppColors.primary,
                ),
              )
            else
              PageView.builder(
                controller: _pageController,
                itemCount: urls.length,
                onPageChanged: (index) => setState(() => _galleryIndex = index),
                itemBuilder: (_, index) => Image.network(
                  urls[index],
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    color: AppColors.primarySoft,
                    child: const Icon(
                      Icons.broken_image_outlined,
                      size: 64,
                      color: AppColors.primary,
                    ),
                  ),
                  loadingBuilder: (_, child, progress) {
                    if (progress == null) return child;
                    return Container(
                      color: AppColors.surfaceMuted,
                      child: const Center(child: CircularProgressIndicator()),
                    );
                  },
                ),
              ),
            if (urls.isNotEmpty)
              Positioned(
                right: 12,
                bottom: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${_galleryIndex + 1} / ${urls.length}',
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, Color background, Color foreground) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildLatestReviews(ProductDetailModel product) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ulasan Pembeli Terbaru',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 10),
          if (product.reviews.isEmpty)
            const Text(
              'Belum ada ulasan untuk produk ini.',
              style: TextStyle(color: AppColors.textSecondary),
            )
          else
            ...product.reviews
                .take(3)
                .map(
                  (review) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ReviewTile(review: review),
                  ),
                ),
          if (product.ratingCount > 0)
            InkWell(
              onTap: _showAllReviews,
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  'Lihat semua ulasan >',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    final product = _product!;
    final outOfStock = product.isOutOfStock;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: (!outOfStock && _qty > 1)
                          ? () => setState(() => _qty--)
                          : null,
                      icon: const Icon(Icons.remove),
                    ),
                    Text(
                      '$_qty',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      onPressed: (!outOfStock && _qty < product.stock)
                          ? () => setState(() => _qty++)
                          : null,
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: outOfStock ? null : _addToCart,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    outOfStock ? 'Stok Habis — Tidak Tersedia' : '+ Keranjang',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review});

  final ReviewModel review;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                review.userName?.isNotEmpty == true
                    ? review.userName!
                    : 'Pembeli',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(
                5,
                (index) => Icon(
                  index < review.rating ? Icons.star : Icons.star_border,
                  size: 15,
                  color: AppColors.warningIcon,
                ),
              ),
            ),
          ],
        ),
        if (review.comment != null && review.comment!.trim().isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            '"${review.comment}"',
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ],
        if (review.createdAt != null) ...[
          const SizedBox(height: 4),
          Text(
            formatTanggal(review.createdAt!),
            style: const TextStyle(color: AppColors.textMuted, fontSize: 11.5),
          ),
        ],
      ],
    );
  }
}

class _AllReviewsSheet extends StatefulWidget {
  const _AllReviewsSheet({
    required this.productId,
    required this.service,
    required this.initialReviews,
  });

  final int productId;
  final ProductDetailService service;
  final List<ReviewModel> initialReviews;

  @override
  State<_AllReviewsSheet> createState() => _AllReviewsSheetState();
}

class _AllReviewsSheetState extends State<_AllReviewsSheet> {
  List<ReviewModel>? _reviews;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final reviews = await widget.service.getProductReviews(widget.productId);
      if (!mounted) return;
      setState(() => _reviews = reviews);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _reviews = widget.initialReviews;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final reviews = _reviews;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderStrong,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Semua Ulasan',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            if (reviews == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (reviews.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  'Belum ada ulasan untuk produk ini.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: reviews.length,
                  separatorBuilder: (_, _) => const Divider(height: 24),
                  itemBuilder: (_, index) =>
                      _ReviewTile(review: reviews[index]),
                ),
              ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _error!,
                      style: const TextStyle(color: AppColors.danger),
                    ),
                  ),
                  TextButton(onPressed: _load, child: const Text('Coba Lagi')),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Format tanggal Indonesia sederhana, contoh: `21 Des 2026`.
String formatTanggal(DateTime date) {
  const bulan = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  final lokal = date.toLocal();
  return '${lokal.day} ${bulan[lokal.month - 1]} ${lokal.year}';
}
