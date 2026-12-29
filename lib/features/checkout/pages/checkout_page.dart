import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/format_currency.dart';
import '../../../core/widgets/app_toast.dart';
import '../models/checkout_model.dart';
import '../providers/checkout_provider.dart';
import '../widgets/checkout_sheets.dart';
import '../widgets/stock_adjusted_dialog.dart';

/// Halaman Checkout Pesanan (Desain F08-01 & Pop-up F08-02 NusaMart).
class CheckoutPage extends StatefulWidget {
  const CheckoutPage({
    super.key,
    this.provider,
    this.cartItems = const [],
    this.startInPreviewMode = false,
    this.onOrderCreated,
    this.onBackToCart,
  });

  final CheckoutProvider? provider;
  final List<CheckoutCartItemInput> cartItems;

  /// Default `false` agar langsung mengambil data dari REST API Laravel.
  final bool startInPreviewMode;

  final void Function(CreatedOrderModel order)? onOrderCreated;
  final VoidCallback? onBackToCart;

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  late final CheckoutProvider _provider;
  late final bool _ownsProvider;

  @override
  void initState() {
    super.initState();
    _ownsProvider = widget.provider == null;
    _provider = widget.provider ?? CheckoutProvider();

    if (widget.startInPreviewMode) {
      _provider.loadPreviewData(
        overrideItems: widget.cartItems.isNotEmpty ? widget.cartItems : null,
      );
    } else {
      _provider.initialize(cartItems: widget.cartItems);
    }
  }

  @override
  void dispose() {
    if (_ownsProvider) {
      _provider.dispose();
    }
    super.dispose();
  }

  Future<void> _onChangeAddress() async {
    if (_provider.addresses.isEmpty) {
      await _openAddAddressSheet();
      return;
    }

    final selected = await showCheckoutAddressSheet(
      context,
      addresses: _provider.addresses,
      selectedId: _provider.selectedAddress?.id,
      onAdd: _openAddAddressSheet,
      onEdit: _openEditAddressSheet,
      onSetPrimary: _setPrimaryAddress,
      onDelete: _deleteAddress,
    );
    if (selected != null && mounted) {
      await _provider.selectAddress(selected);
    }
  }

  Future<void> _openAddAddressSheet() async {
    final saved = await showAddressFormSheet(
      context,
      forcePrimary: _provider.addresses.isEmpty,
      onSubmit: ({
        required String recipientName,
        required String phone,
        required String fullAddress,
        required bool isPrimary,
      }) async {
        await _provider.addAddress(
          recipientName: recipientName,
          phone: phone,
          fullAddress: fullAddress,
          isPrimary: isPrimary,
        );
      },
    );
    if (saved && mounted) {
      AppToast.showSuccess(context, 'Alamat baru berhasil ditambahkan.');
    }
  }

  Future<void> _openEditAddressSheet(CheckoutAddressModel address) async {
    final saved = await showAddressFormSheet(
      context,
      initial: address,
      forcePrimary: false,
      onSubmit: ({
        required String recipientName,
        required String phone,
        required String fullAddress,
        required bool isPrimary,
      }) async {
        await _provider.updateAddress(
          id: address.id,
          recipientName: recipientName,
          phone: phone,
          fullAddress: fullAddress,
          isPrimary: isPrimary,
        );
      },
    );
    if (saved && mounted) {
      AppToast.showSuccess(context, 'Alamat berhasil diperbarui.');
    }
  }

  Future<void> _setPrimaryAddress(CheckoutAddressModel address) async {
    try {
      await _provider.setPrimaryAddress(address.id);
      if (!mounted) return;
      AppToast.showSuccess(context, 'Alamat utama berhasil diperbarui.');
    } on ApiException catch (e) {
      if (!mounted) return;
      AppToast.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppToast.showError(context, 'Gagal mengubah alamat utama.');
    }
  }

  Future<void> _deleteAddress(CheckoutAddressModel address) async {
    try {
      await _provider.deleteAddress(address.id);
      if (!mounted) return;
      AppToast.showSuccess(context, 'Alamat berhasil dihapus.');
    } on ApiException catch (e) {
      if (!mounted) return;
      AppToast.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppToast.showError(context, 'Gagal menghapus alamat.');
    }
  }

  Future<void> _onChangeCourier() async {
    if (_provider.couriers.isEmpty) return;
    final selected = await showCheckoutCourierSheet(
      context,
      couriers: _provider.couriers,
      selectedCode: _provider.selectedCourier?.code,
      totalWeightGrams: _provider.summary?.totalWeightGrams ?? 0,
    );
    if (selected != null && mounted) {
      await _provider.selectCourier(selected);
    }
  }

  Future<void> _onTapVoucher() async {
    final result = await showVoucherSheet(
      context,
      currentCode: _provider.voucherCode,
    );
    if (result != null && mounted) {
      await _provider.applyVoucher(result.isEmpty ? null : result);
    }
  }

  Future<void> _onSubmitOrder() async {
    try {
      final order = await _provider.submitOrder();
      if (order == null || !mounted) return;

      if (widget.onOrderCreated != null) {
        widget.onOrderCreated!(order);
      } else {
        AppToast.showSuccess(
          context,
          'Pesanan ${order.orderNumber} dibuat. Lanjut ke pembayaran.',
        );
      }
    } on CheckoutConflictException catch (conflict) {
      if (!mounted) return;
      final action = await StockAdjustedDialog.show(
        context,
        message: conflict.message,
      );
      if (!mounted) return;

      if (action == StockAdjustedAction.backToCart) {
        if (widget.onBackToCart != null) {
          widget.onBackToCart!();
        } else {
          Navigator.of(context).maybePop();
        }
      } else if (action == StockAdjustedAction.adjustAndContinue) {
        await _provider.applyAdjustments(conflict.adjustments);
        if (!mounted) return;
        AppToast.showSuccess(
          context,
          'Jumlah pesanan disesuaikan dengan stok terbaru.',
        );
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      AppToast.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppToast.showError(context, 'Gagal membuat pesanan. Silakan coba lagi.');
    }
  }

  /// Helper demo untuk langsung mencoba Pop-up F08-02 ("Stok Produk Berubah")
  /// dari mode preview.
  Future<void> _previewStockAdjustedPopup() async {
    final action = await StockAdjustedDialog.show(
      context,
      message:
          'Stok Kopi Gayo Arabica saat ini tersisa 1.\n'
          'Jumlah pesanan Anda disesuaikan otomatis atau ubah item '
          'sebelum membuat pesanan.',
    );
    if (!mounted) return;
    if (action == StockAdjustedAction.backToCart) {
      Navigator.of(context).maybePop();
    } else if (action == StockAdjustedAction.adjustAndContinue) {
      AppToast.showSuccess(context, 'Stok & ringkasan telah disesuaikan.');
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
                Expanded(child: _buildBody()),
                _buildBottomCta(),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Header persis desain F08-01:
  /// tombol back abu bulat + "Checkout Pesanan" + "Validasi stok & harga terbaru"
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(color: AppColors.border),
        ),
      ),
      child: Row(
        children: [
          Material(
            color: AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              onTap: () => Navigator.of(context).maybePop(),
              borderRadius: BorderRadius.circular(10),
              child: const SizedBox(
                width: 34,
                height: 34,
                child: Icon(
                  Icons.chevron_left_rounded,
                  size: 22,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Checkout Pesanan',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
                SizedBox(height: 1),
                Text(
                  'Validasi stok & harga terbaru',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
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

    final address = _provider.selectedAddress;
    final courier = _provider.selectedCourier;
    final summary = _provider.summary;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      child: Column(
        children: [
          _buildAddressCard(address),
          const SizedBox(height: 12),
          _buildCourierCard(courier, summary),
          const SizedBox(height: 12),
          _buildVoucherCard(summary),
          const SizedBox(height: 12),
          _buildSummaryCard(summary),
          if (_provider.isPreviewMode) ...[
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _previewStockAdjustedPopup,
                icon: const Icon(
                  Icons.warning_amber_rounded,
                  size: 16,
                  color: AppColors.warning,
                ),
                label: const Text(
                  'Simulasi Popup Stok Berubah',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.warning,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAddressCard(CheckoutAddressModel? address) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  address?.isPrimary == false
                      ? 'Alamat Pengiriman'
                      : 'Alamat Utama',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: _onChangeAddress,
                child: Text(
                  address == null ? 'Tambah' : 'Ganti',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            address == null
                ? 'Belum ada alamat pengiriman'
                : '${address.recipientName} • ${address.phone}',
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            address?.fullAddress ??
                'Tap "Tambah" untuk menambahkan alamat tujuan.',
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCourierCard(
    ShippingCourierModel? courier,
    CheckoutSummaryModel? summary,
  ) {
    final cost = courier == null
        ? 0.0
        : (summary?.shippingCost ??
            courier.costForWeight(summary?.totalWeightGrams ?? 0));

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: _onChangeCourier,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Jasa Pengiriman',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      courier?.displayName ?? 'Pilih jasa pengiriman',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    formatRupiah(cost),
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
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

  Widget _buildVoucherCard(CheckoutSummaryModel? summary) {
    final voucher = summary?.voucher;
    final hasVoucher = voucher != null && voucher.discountAmount > 0;

    return Material(
      color: AppColors.warningSoft,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: _onTapVoucher,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFFDE68A)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Voucher Promo (Opsional)',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.warning,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                hasVoucher
                    ? 'Hemat ${formatRupiah(voucher.discountAmount)} • Kode: ${voucher.code}'
                    : 'Ketuk untuk memasukkan kode voucher promo',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard(CheckoutSummaryModel? summary) {
    final totalQty = summary?.totalQty ?? 0;
    final totalWeight = summary?.totalWeightGrams ?? 0;
    final subtotal = summary?.subtotal ?? 0;
    final shippingCost = summary?.shippingCost ?? 0;
    final discount = summary?.discountAmount ?? 0;
    final total = summary?.total ?? 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ringkasan Pembayaran',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          _SummaryRow(
            label: 'Subtotal ($totalQty item)',
            value: formatRupiah(subtotal),
          ),
          const SizedBox(height: 8),
          _SummaryRow(
            label: 'Ongkos Kirim (${totalWeight}g)',
            value: formatRupiah(shippingCost),
          ),
          if (discount > 0) ...[
            const SizedBox(height: 8),
            _SummaryRow(
              label: 'Potongan Voucher',
              value: formatRupiah(-discount),
              labelColor: AppColors.success,
              valueColor: AppColors.success,
            ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: AppColors.border),
          ),
          Row(
            children: [
              const Text(
                'Total Tagihan',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                formatRupiah(total),
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomCta() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(
        color: AppColors.background,
      ),
      child: SizedBox(
        width: double.infinity,
        height: 48,
        child: ElevatedButton(
          onPressed: _provider.isSubmitting ? null : _onSubmitOrder,
          style: ElevatedButton.styleFrom(
            elevation: 0,
            backgroundColor: AppColors.primary,
            disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.6),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: _provider.isSubmitting
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Colors.white,
                  ),
                )
              : const Text(
                  'Buat Pesanan & Lanjut Bayar',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.labelColor = AppColors.textSecondary,
    this.valueColor = AppColors.textPrimary,
  });

  final String label;
  final String value;
  final Color labelColor;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              color: labelColor,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

