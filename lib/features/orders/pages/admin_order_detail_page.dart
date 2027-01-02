import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/format_currency.dart';
import '../../products/pages/product_detail_page.dart' show formatTanggal;
import '../models/admin_order_model.dart';
import '../services/admin_order_service.dart';
import '../widgets/order_status_chip.dart';

/// Detail pesanan admin (F11): ringkasan, item, rincian biaya, linimasa,
/// form jasa pengiriman + nomor resi, dan aksi ubah status.
///
/// Mengembalikan `true` lewat Navigator.pop bila status pernah berubah,
/// agar daftar pesanan di-refresh.
class AdminOrderDetailPage extends StatefulWidget {
  const AdminOrderDetailPage({super.key, required this.orderId, this.service});

  final int orderId;

  /// Opsional, untuk pengujian.
  final AdminOrderService? service;

  @override
  State<AdminOrderDetailPage> createState() => _AdminOrderDetailPageState();
}

class _AdminOrderDetailPageState extends State<AdminOrderDetailPage> {
  late final AdminOrderService _service = widget.service ?? AdminOrderService();
  final TextEditingController _courier = TextEditingController();
  final TextEditingController _tracking = TextEditingController();

  AdminOrder? _order;
  bool _loading = true;
  bool _updating = false;
  bool _changed = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _courier.dispose();
    _tracking.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final order = await _service.getOrderDetail(widget.orderId);
      if (!mounted) return;
      setState(() {
        _order = order;
        _loading = false;
        if (_courier.text.isEmpty && order.courier != null) {
          _courier.text = order.courier!;
        }
        if (_tracking.text.isEmpty && order.trackingNumber != null) {
          _tracking.text = order.trackingNumber!;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _updateStatus(
    String status, {
    String? cancellationReason,
  }) async {
    if (_updating) return;
    setState(() => _updating = true);
    try {
      await _service.updateStatus(
        orderId: widget.orderId,
        status: status,
        trackingNumber: _tracking.text,
        courier: _courier.text,
        cancellationReason: cancellationReason,
      );
      if (!mounted) return;
      _changed = true;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Status pesanan diubah menjadi ${OrderStatus.label(status)}.',
          ),
        ),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  Future<void> _kirim() async {
    if (_tracking.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nomor resi wajib diisi saat status Dikirim.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }
    await _updateStatus(OrderStatus.dikirim);
  }

  Future<void> _confirmCancel() async {
    final order = _order;
    if (order == null) return;
    final reasonController = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        icon: const Icon(Icons.cancel_outlined, color: AppColors.danger),
        title: const Text(
          'Batalkan Pesanan Ini?',
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Stok ${order.totalItems} barang akan dikembalikan otomatis. '
              'Alasan pembatalan wajib diisi untuk pelanggan:',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: reasonController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Contoh: Stok gudang rusak saat pengemasan',
                filled: true,
                fillColor: AppColors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Kembali'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    final value = reasonController.text.trim();
                    if (value.isEmpty) {
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        const SnackBar(
                          content: Text('Alasan pembatalan wajib diisi.'),
                          backgroundColor: AppColors.danger,
                        ),
                      );
                      return;
                    }
                    Navigator.pop(dialogContext, value);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.danger,
                  ),
                  child: const Text('Konfirmasi Batal'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    Future<void>.delayed(
      const Duration(milliseconds: 350),
      reasonController.dispose,
    );
    if (reason == null || !mounted) return;
    await _updateStatus(OrderStatus.dibatalkan, cancellationReason: reason);
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _changed);
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Kelola Pesanan',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              Text(
                order == null
                    ? 'Detail pesanan'
                    : '${order.orderNumber} • ${order.statusLabel}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        body: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading && _order == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _order == null) {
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
                'Gagal Memuat Detail Pesanan',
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

    final order = _order!;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          _summaryCard(order),
          const SizedBox(height: 16),
          _itemsCard(order),
          const SizedBox(height: 16),
          _costCard(order),
          if (order.statusLogs.isNotEmpty) ...[
            const SizedBox(height: 16),
            _timelineCard(order),
          ],
          const SizedBox(height: 20),
          _shippingForm(order),
          const SizedBox(height: 16),
          _actions(order),
          const SizedBox(height: 16),
          _transitionInfo(),
        ],
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }

  Widget _summaryCard(AdminOrder order) {
    final kurirAlamat = [
      if (order.courier != null && order.courier!.isNotEmpty) order.courier!,
      if (order.addressSummary != null) order.addressSummary!,
    ].join(' • ');
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OrderStatusChip(status: order.status, label: order.statusLabel),
          const SizedBox(height: 12),
          Text(
            '${order.customerName?.isNotEmpty == true ? order.customerName : 'Pelanggan'}'
            ' • ${order.totalItems} Barang',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: AppColors.textPrimary,
            ),
          ),
          if (kurirAlamat.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              kurirAlamat,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ],
          if (order.trackingNumber != null &&
              order.trackingNumber!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'No. Resi: ${order.trackingNumber}',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ],
          if (order.cancellationReason != null &&
              order.cancellationReason!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Alasan batal: ${order.cancellationReason}',
              style: const TextStyle(color: AppColors.danger),
            ),
          ],
        ],
      ),
    );
  }

  Widget _itemsCard(AdminOrder order) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Item Pesanan',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 12),
          if (order.items.isEmpty)
            const Text(
              'Tidak ada item.',
              style: TextStyle(color: AppColors.textSecondary),
            )
          else
            ...order.items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${item.quantity}x ${item.productName}',
                        style: const TextStyle(color: AppColors.textPrimary),
                      ),
                    ),
                    Text(
                      formatRupiah(item.subtotal),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _costRow(String label, double value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: bold ? AppColors.textPrimary : AppColors.textSecondary,
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          Text(
            formatRupiah(value),
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.w600,
              color: bold ? AppColors.primary : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _costCard(AdminOrder order) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Rincian Biaya',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 12),
          if (order.subtotal != null) _costRow('Subtotal', order.subtotal!),
          if (order.shippingCost != null)
            _costRow('Ongkos Kirim', order.shippingCost!),
          _costRow('Total', order.total, bold: true),
        ],
      ),
    );
  }

  Widget _timelineCard(AdminOrder order) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Linimasa Status Pesanan',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 14),
          ...order.statusLogs.asMap().entries.map((entry) {
            final log = entry.value;
            final isLast = entry.key == order.statusLogs.length - 1;
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      if (!isLast)
                        const Expanded(
                          child: VerticalDivider(
                            width: 12,
                            thickness: 2,
                            color: AppColors.border,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            log.statusLabel,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (log.createdAt != null)
                            Text(
                              formatTanggal(log.createdAt!),
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          if (log.note != null && log.note!.isNotEmpty)
                            Text(
                              log.note!,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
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
    );
  }

  Widget _shippingForm(AdminOrder order) {
    final editable = order.status == OrderStatus.diproses;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel('Jasa Pengiriman'),
        TextField(
          controller: _courier,
          enabled: editable,
          decoration: _inputDecoration('Contoh: JNE Reguler'),
        ),
        const SizedBox(height: 14),
        _fieldLabel('Nomor Resi (Wajib untuk Kirim)'),
        TextField(
          controller: _tracking,
          enabled: editable,
          decoration: _inputDecoration('Contoh: JNE8829104421'),
        ),
      ],
    );
  }

  Widget _actions(AdminOrder order) {
    final children = <Widget>[];

    if (order.status == OrderStatus.diproses) {
      children.add(
        FilledButton(
          onPressed: _updating ? null : _kirim,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(
            _updating ? 'Memproses...' : 'Update Status: Dikirim (API)',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      );
    } else if (order.status == OrderStatus.dikirim) {
      children.add(
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFDBEAFE),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Row(
            children: [
              Icon(
                Icons.local_shipping_outlined,
                color: Color(0xFF1D4ED8),
                size: 20,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Menunggu pelanggan menekan tombol "Terima Barang" untuk menyelesaikan pesanan.',
                  style: TextStyle(
                    color: Color(0xFF1E3A8A),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final canCancel =
        order.status == OrderStatus.menungguPembayaran ||
        order.status == OrderStatus.diproses;
    if (canCancel) {
      if (children.isNotEmpty) children.add(const SizedBox(height: 12));
      children.add(
        OutlinedButton(
          onPressed: _updating ? null : _confirmCancel,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.danger,
            side: const BorderSide(color: AppColors.danger),
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text(
            'Batalkan Pesanan',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      );
    }

    if (children.isEmpty) return const SizedBox.shrink();
    return Column(children: children);
  }

  Widget _transitionInfo() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Aturan Transisi Status',
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Diproses → Dikirim (Admin) → Selesai (dikonfirmasi Pelanggan).\n'
            'Pembatalan mengembalikan stok otomatis.',
            style: TextStyle(color: AppColors.textSecondary, height: 1.45),
          ),
        ],
      ),
    );
  }
}
