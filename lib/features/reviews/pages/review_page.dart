import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/format_currency.dart';
import '../models/review_model.dart';
import '../services/review_service.dart';

/// Halaman Beri Ulasan Produk (F14).
///
/// Dipanggil dari riwayat/detail pesanan (F12, bagian teman) untuk produk
/// pada pesanan berstatus Selesai, contoh:
/// `ReviewPage(orderItemId: item.id, productName: item.productName)`.
/// Mengembalikan `true` lewat Navigator.pop bila ulasan baru terkirim.
class ReviewPage extends StatefulWidget {
  const ReviewPage({
    super.key,
    required this.orderItemId,
    required this.productName,
    this.orderNumber,
    this.quantity,
    this.price,
    this.imageUrl,
    this.service,
  });

  final int orderItemId;
  final String productName;
  final String? orderNumber;
  final int? quantity;
  final double? price;
  final String? imageUrl;

  /// Opsional, untuk pengujian.
  final ReviewService? service;

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  late final ReviewService _service = widget.service ?? ReviewService();
  final TextEditingController _comment = TextEditingController();

  static const _ratingLabels = [
    'Sangat Buruk',
    'Buruk',
    'Cukup',
    'Puas',
    'Sangat Puas',
  ];

  bool _loading = true;
  bool _submitting = false;
  String? _error;
  ReviewModel? _existing;
  int _rating = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final existing = await _service.getExistingReview(widget.orderItemId);
      if (!mounted) return;
      setState(() {
        _existing = existing;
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

  Future<void> _submit() async {
    if (_rating == 0 || _submitting) return;
    setState(() => _submitting = true);
    try {
      final review = await _service.submitReview(
        orderItemId: widget.orderItemId,
        rating: _rating,
        comment: _comment.text,
      );
      if (!mounted) return;
      setState(() {
        _existing = review;
        _submitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ulasan berhasil dikirim. Terima kasih!')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final sudahDiulas = _existing != null;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              sudahDiulas ? 'Ulasan Anda' : 'Beri Ulasan Produk',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            Text(
              widget.orderNumber != null && widget.orderNumber!.isNotEmpty
                  ? 'Pesanan Selesai • ${widget.orderNumber}'
                  : '1 ulasan per produk per pesanan',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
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
                'Gagal Memuat Ulasan',
                style: TextStyle(
                  color: AppColors.danger,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary),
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
    return _existing != null ? _buildReadOnly(_existing!) : _buildForm();
  }

  Widget _productCard() {
    final detail = <String>[
      if (widget.quantity != null) '${widget.quantity} barang',
      if (widget.price != null) formatRupiah(widget.price!),
    ].join(' • ');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 56,
              height: 56,
              child: (widget.imageUrl != null && widget.imageUrl!.isNotEmpty)
                  ? Image.network(
                      widget.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _imagePlaceholder(),
                    )
                  : _imagePlaceholder(),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.productName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (detail.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    detail,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      color: AppColors.primarySoft,
      child: const Icon(Icons.image_outlined, color: AppColors.primary),
    );
  }

  Widget _stars(int rating, {void Function(int)? onTap, double size = 36}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (index) {
        final value = index + 1;
        final icon = Icon(
          value <= rating ? Icons.star : Icons.star_border,
          size: size,
          color: value <= rating
              ? AppColors.warningIcon
              : AppColors.borderStrong,
        );
        if (onTap == null) return icon;
        return IconButton(
          onPressed: () => onTap(value),
          icon: icon,
          tooltip: '$value bintang',
        );
      }),
    );
  }

  Widget _buildReadOnly(ReviewModel review) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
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
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.successSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Sudah Diulas',
                  style: TextStyle(
                    color: AppColors.success,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                widget.productName,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _stars(review.rating, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    '(${review.rating}/5)',
                    style: const TextStyle(
                      color: AppColors.warning,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              if (review.comment != null &&
                  review.comment!.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  '"${review.comment}"',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Ulasan yang sudah dikirim bersifat read-only.',
          style: TextStyle(color: AppColors.textMuted, fontSize: 12.5),
        ),
      ],
    );
  }

  Widget _buildForm() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _productCard(),
        const SizedBox(height: 28),
        const Text(
          'Pilih Rating Bintang (Wajib 1–5)',
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 10),
        Center(
          child: _stars(
            _rating,
            onTap: (value) => setState(() => _rating = value),
          ),
        ),
        const SizedBox(height: 6),
        if (_rating == 0)
          const Text(
            'Pilih rating bintang terlebih dahulu',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.danger,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          )
        else
          Text(
            '$_rating dari 5 — ${_ratingLabels[_rating - 1]}!',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        const SizedBox(height: 28),
        const Text(
          'Tulis Ulasan (Opsional)',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _comment,
          maxLines: 5,
          maxLength: 1000,
          decoration: InputDecoration(
            hintText: 'Ceritakan pengalaman Anda dengan produk ini...',
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.border),
            ),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: (_rating == 0 || _submitting) ? null : _submit,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: _submitting
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : const Text(
                  'Kirim Ulasan',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
        ),
      ],
    );
  }
}
