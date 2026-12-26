import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/custom_dialog.dart';
import '../../models/product_model.dart';
import '../../providers/admin_product_provider.dart';
import '../../widgets/admin_product_card.dart';
import '../../widgets/product_form_sheet.dart';

/// Layar Admin: Kelola Produk & Dialog Nonaktifkan (Desain F04-03 NusaMart).
class AdminProductsPage extends StatefulWidget {
  const AdminProductsPage({
    super.key,
    this.provider,
    this.startInPreviewMode = false,
  });

  final AdminProductProvider? provider;

  /// Set `true` jika ingin langsung melihat preview UI tanpa menunggu API Laravel.
  final bool startInPreviewMode;

  @override
  State<AdminProductsPage> createState() => _AdminProductsPageState();
}

class _AdminProductsPageState extends State<AdminProductsPage> {
  late final AdminProductProvider _provider;
  late final bool _ownsProvider;

  @override
  void initState() {
    super.initState();
    _ownsProvider = widget.provider == null;
    _provider = widget.provider ?? AdminProductProvider();

    if (widget.startInPreviewMode) {
      _provider.loadPreviewData();
    } else {
      _provider.loadAll();
    }
  }

  @override
  void dispose() {
    if (_ownsProvider) {
      _provider.dispose();
    }
    super.dispose();
  }

  Future<void> _onAddProduct() async {
    final result = await ProductFormSheet.show(
      context,
      categories: _provider.categories,
    );

    if (result == null || !mounted) return;

    final (product, image) = result;

    final error = await _provider.createProduct(product, images: image);

    if (!mounted) return;

    if (error != null) {
      AppToast.showError(context, error);
    } else {
      AppToast.showSuccess(context, 'Produk berhasil ditambahkan');
    }
  }

  Future<void> _onEditProduct(ProductModel product) async {
    final result = await ProductFormSheet.show(
      context,
      categories: _provider.categories,
      initialProduct: product,
    );

    if (result == null || !mounted) return;

    final (updatedProduct, image) = result;

    final error = await _provider.updateProduct(updatedProduct, images: image);

    if (!mounted) return;

    if (error != null) {
      AppToast.showError(context, error);
    } else {
      AppToast.showSuccess(context, 'Perubahan produk disimpan');
    }
  }

  Future<void> _onDeactivateOrDelete(ProductModel product) async {
    if (product.hasOrders) {
      // Sesuai desain F04-03: Dialog "Nonaktifkan Produk?"
      final confirmed = await CustomDialog.showConfirm(
        context,
        title: 'Nonaktifkan Produk?',
        message:
            'Produk ini sudah pernah dipesan. Produk akan dinonaktifkan '
            '(bukan dihapus) agar riwayat pesanan utuh.',
        cancelLabel: 'Batal',
        confirmLabel: 'Nonaktifkan',
        confirmColor: AppColors.primary,
        iconBgColor: AppColors.warningSoft,
        iconColor: AppColors.warningIcon,
      );
      if (!confirmed || !mounted) return;

      final error = await _provider.deactivateProduct(product);
      if (!mounted) return;

      if (error != null) {
        AppToast.showError(context, error);
      } else {
        AppToast.showSuccess(context, 'Produk berhasil dinonaktifkan');
      }
      return;
    }

    final confirmed = await CustomDialog.showConfirm(
      context,
      title: 'Hapus Produk?',
      message:
          'Produk "${product.name}" belum pernah dipesan dan akan dihapus permanen.',
      cancelLabel: 'Batal',
      confirmLabel: 'Hapus',
      confirmColor: AppColors.danger,
      iconBgColor: AppColors.dangerSoft,
      iconColor: AppColors.danger,
      icon: Icons.delete_outline_rounded,
    );
    if (!confirmed || !mounted) return;

    final error = await _provider.deleteProduct(product);
    if (!mounted) return;

    if (error != null) {
      AppToast.showError(context, error);
    } else {
      AppToast.showSuccess(context, 'Produk berhasil dihapus');
    }
  }

  Future<void> _onActivate(ProductModel product) async {
    final error = await _provider.activateProduct(product);
    if (!mounted) return;

    if (error != null) {
      AppToast.showError(context, error);
    } else {
      AppToast.showSuccess(context, 'Produk diaktifkan kembali');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _provider,
          builder: (context, _) {
            return Column(
              children: [
                _buildHeader(),
                if (_provider.isPreviewMode) _buildPreviewBanner(),
                Expanded(child: _buildBody()),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Header persis sesuai desain F04-03:
  /// "Kelola Produk" + "Penanda stok menipis & habis" + tombol "+ Produk"
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 16, 14),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kelola Produk',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Penanda stok menipis & habis',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Material(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              onTap: _provider.isSubmitting ? null : _onAddProduct,
              borderRadius: BorderRadius.circular(10),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                child: Text(
                  '+ Produk',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      color: AppColors.warningSoft,
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 15,
            color: AppColors.warning,
          ),
          const SizedBox(width: 6),
          const Expanded(
            child: Text(
              'Mode preview data contoh (offline)',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.warning,
              ),
            ),
          ),
          GestureDetector(
            onTap: _provider.loadAll,
            child: const Text(
              'Muat API',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: AppColors.warning,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_provider.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (_provider.errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.dangerSoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.danger.withValues(alpha: 0.2),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Gagal Memuat Produk',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.danger,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _provider.errorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _provider.loadPreviewData,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          backgroundColor: AppColors.surface,
                          side: const BorderSide(color: AppColors.borderStrong),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Preview UI',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _provider.loadAll,
                        style: ElevatedButton.styleFrom(
                          elevation: 0,
                          backgroundColor: AppColors.danger,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Coba Lagi',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    final items = _provider.filteredProducts;
    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.inventory_2_outlined,
                size: 44,
                color: AppColors.textMuted,
              ),
              const SizedBox(height: 10),
              const Text(
                'Belum Ada Produk',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Tekan tombol "+ Produk" di kanan atas untuk menambahkan produk pertama.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async {
        if (_provider.isPreviewMode) {
          _provider.loadPreviewData();
        } else {
          await _provider.loadAll();
        }
      },
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final product = items[index];
          return AdminProductCard(
            product: product,
            onEdit: () => _onEditProduct(product),
            onDeactivateOrDelete: () => _onDeactivateOrDelete(product),
            onActivate: () => _onActivate(product),
          );
        },
      ),
    );
  }
}
