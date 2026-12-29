import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/format_currency.dart';
import '../../../f09_pembayaran.dart';
import '../../invoice/invoice_page.dart';
import '../../products/pages/product_detail_page.dart' show formatTanggal;
import '../../reviews/pages/review_page.dart';
import '../models/admin_order_model.dart';
import '../services/customer_order_service.dart';
import '../widgets/order_status_chip.dart';

/// Detail & Linimasa Lacak Pesanan pelanggan (F12).
///
/// Menampilkan status terkini, linimasa perubahan status, info pengiriman &
/// resi, daftar item, rincian biaya, serta tombol konfirmasi pesanan diterima.
class CustomerOrderDetailPage extends StatefulWidget {
  const CustomerOrderDetailPage({
    super.key,
    required this.orderId,
    this.service,
  });

  final int orderId;
  final CustomerOrderService? service;

  @override
  State<CustomerOrderDetailPage> createState() =>
      _CustomerOrderDetailPageState();
}

class _CustomerOrderDetailPageState extends State<CustomerOrderDetailPage> {
  late final CustomerOrderService _service =
      widget.service ?? CustomerOrderService();

  AdminOrder? _order;
  bool _loading = true;
  bool _confirming = false;
  bool _changed = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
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
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _confirmReceived() async {
    final order = _order;
    if (order == null || _confirming) return;

    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        icon: const Icon(
          Icons.inventory_2_outlined,
          color: AppColors.primary,
          size: 32,
        ),
        title: const Text(
          'Konfirmasi Pesanan Diterima?',
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        content: Text(
          'Pastikan pesanan ${order.orderNumber} sudah diterima dengan lengkap '
          'dan sesuai. Setelah dikonfirmasi, pesanan akan selesai.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary, height: 1.4),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya, Sudah Diterima'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;

    setState(() => _confirming = true);
    try {
      final updated = await _service.confirmReceived(order.id);
      if (!mounted) return;
      _changed = true;
      setState(() {
        _order = updated;
        _confirming = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pesanan berhasil dikonfirmasi diterima!'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _confirming = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _copyResi(String resi) async {
    await Clipboard.setData(ClipboardData(text: resi));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Nomor resi berhasil disalin'),
        backgroundColor: AppColors.primary,
      ),
    );
  }

  Future<void> _openPayment() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PaymentPage()),
    );
    if (mounted) {
      _changed = true;
      _load();
    }
  }

  void _openInvoice(int orderId) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => InvoicePage(orderId: orderId)),
    );
  }

  Future<void> _openReview(AdminOrder order, AdminOrderItem item) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReviewPage(
          orderItemId: item.id,
          productName: item.productName,
          orderNumber: order.orderNumber,
          quantity: item.quantity,
          price: item.price,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _changed);
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(height: 1, color: AppColors.border),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Detail & Lacak Pesanan',
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              if (_order != null)
                Text(
                  _order!.orderNumber,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
        body: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : _error != null || _order == null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _error ?? 'Pesanan tidak ditemukan',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                        ),
                        onPressed: _load,
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                ),
              )
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildStatusCard(_order!),
                    const SizedBox(height: 12),
                    _buildTimelineCard(_order!),
                    const SizedBox(height: 12),
                    _buildShippingCard(_order!),
                    const SizedBox(height: 12),
                    _buildItemsCard(_order!),
                    const SizedBox(height: 12),
                    _buildCostCard(_order!),
                    const SizedBox(height: 20),
                    _buildActions(_order!),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _card({required Widget child}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.border),
    ),
    child: child,
  );

  Widget _buildStatusCard(AdminOrder order) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Status Pesanan',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              OrderStatusChip(status: order.status, label: order.statusLabel),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            order.orderNumber,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          if (order.createdAt != null) ...[
            const SizedBox(height: 2),
            Text(
              'Dipesan pada ${formatTanggal(order.createdAt!)}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          if (order.status == OrderStatus.dibatalkan &&
              order.cancellationReason != null &&
              order.cancellationReason!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.dangerSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Alasan pembatalan: ${order.cancellationReason}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.danger,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTimelineCard(AdminOrder order) {
    final logs = order.statusLogs;
    final entries = logs.isNotEmpty
        ? logs
              .map(
                (l) => _TimelineEntry(
                  title: l.statusLabel,
                  subtitle: l.note?.trim().isNotEmpty == true ? l.note! : null,
                  time: l.createdAt != null ? formatTanggal(l.createdAt!) : null,
                  isCompleted: true,
                  isCurrent: l == logs.last,
                ),
              )
              .toList()
        : _buildDefaultTimeline(order.status);

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Linimasa Perubahan Status',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          ...List.generate(entries.length, (i) {
            final e = entries[i];
            final isLast = i == entries.length - 1;
            final dotColor = e.isCancelled
                ? AppColors.danger
                : e.isCurrent
                ? AppColors.primary
                : e.isCompleted
                ? AppColors.success
                : AppColors.borderStrong;

            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 24,
                    child: Column(
                      children: [
                        Container(
                          width: e.isCurrent ? 14 : 10,
                          height: e.isCurrent ? 14 : 10,
                          margin: const EdgeInsets.only(top: 3),
                          decoration: BoxDecoration(
                            color: dotColor,
                            shape: BoxShape.circle,
                            boxShadow: e.isCurrent
                                ? [
                                    BoxShadow(
                                      color: dotColor.withValues(alpha: 0.35),
                                      blurRadius: 6,
                                      spreadRadius: 2,
                                    ),
                                  ]
                                : null,
                          ),
                        ),
                        if (!isLast)
                          Expanded(
                            child: Container(
                              width: 2,
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              color: e.isCompleted
                                  ? AppColors.primary.withValues(alpha: 0.4)
                                  : AppColors.border,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            e.title,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: e.isCurrent
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: e.isCancelled
                                  ? AppColors.danger
                                  : e.isCompleted || e.isCurrent
                                  ? AppColors.textPrimary
                                  : AppColors.textMuted,
                            ),
                          ),
                          if (e.subtitle != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              e.subtitle!,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                          if (e.time != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              e.time!,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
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

  List<_TimelineEntry> _buildDefaultTimeline(String status) {
    if (status == OrderStatus.dibatalkan) {
      return const [
        _TimelineEntry(
          title: 'Pesanan Dibuat',
          subtitle: 'Menunggu pembayaran dari pembeli',
          isCompleted: true,
        ),
        _TimelineEntry(
          title: 'Dibatalkan',
          subtitle: 'Pesanan ini telah dibatalkan',
          isCompleted: true,
          isCurrent: true,
          isCancelled: true,
        ),
      ];
    }

    const steps = [
      (OrderStatus.menungguPembayaran, 'Menunggu Pembayaran'),
      (OrderStatus.menungguVerifikasi, 'Menunggu Verifikasi Pembayaran'),
      (OrderStatus.diproses, 'Diproses oleh Toko'),
      (OrderStatus.dikirim, 'Dalam Pengiriman'),
      (OrderStatus.selesai, 'Pesanan Selesai'),
    ];
    final activeIdx = steps.indexWhere((s) => s.$1 == status);
    return List.generate(steps.length, (i) {
      final completed = activeIdx >= 0 && i <= activeIdx;
      return _TimelineEntry(
        title: steps[i].$2,
        isCompleted: completed,
        isCurrent: i == activeIdx,
      );
    });
  }

  Widget _buildShippingCard(AdminOrder order) {
    final address = order.addressSummary;
    final hasTracking =
        order.trackingNumber != null && order.trackingNumber!.trim().isNotEmpty;

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Informasi Pengiriman',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.local_shipping_outlined,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  order.courier?.isNotEmpty == true
                      ? order.courier!
                      : 'Kurir reguler',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          if (hasTracking) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Nomor Resi',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          order.trackingNumber!,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _copyResi(order.trackingNumber!),
                    icon: const Icon(Icons.copy, size: 16),
                    label: const Text('Salin'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (address != null) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    address,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildItemsCard(AdminOrder order) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Produk Dipesan (${order.totalItems})',
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          if (order.items.isEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              'Detail item belum tersedia.',
              style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
          ] else ...[
            const SizedBox(height: 10),
            ...order.items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.productName,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                '${item.quantity} × ${formatRupiah(item.price)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          formatRupiah(item.subtotal),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    if (order.status == OrderStatus.selesai) ...[
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () => _openReview(order, item),
                          icon: const Icon(Icons.rate_review_outlined, size: 16),
                          label: const Text('Beri Ulasan'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCostCard(AdminOrder order) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Rincian Pembayaran',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          if (order.subtotal != null)
            _costRow('Subtotal', formatRupiah(order.subtotal!)),
          if (order.shippingCost != null) ...[
            const SizedBox(height: 6),
            _costRow('Ongkos Kirim', formatRupiah(order.shippingCost!)),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: AppColors.border),
          ),
          Row(
            children: [
              const Text(
                'Total Pembayaran',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                formatRupiah(order.total),
                style: const TextStyle(
                  fontSize: 16,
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

  Widget _costRow(String label, String value) => Row(
    children: [
      Text(
        label,
        style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
      ),
      const Spacer(),
      Text(
        value,
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
    ],
  );

  Widget _buildActions(AdminOrder order) {
    final actions = <Widget>[];

    if (order.status == OrderStatus.menungguPembayaran) {
      actions.add(
        SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: _openPayment,
            icon: const Icon(Icons.payment),
            label: const Text(
              'Bayar Sekarang',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      );
    }

    if (order.status == OrderStatus.dikirim) {
      actions.add(
        SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: _confirming ? null : _confirmReceived,
            icon: _confirming
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.check_circle_outline),
            label: Text(
              _confirming
                  ? 'Mengonfirmasi...'
                  : 'Konfirmasi Pesanan Diterima',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      );
    }

    if (order.status == OrderStatus.diproses ||
        order.status == OrderStatus.dikirim ||
        order.status == OrderStatus.selesai) {
      if (actions.isNotEmpty) actions.add(const SizedBox(height: 10));
      actions.add(
        SizedBox(
          width: double.infinity,
          height: 46,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
            ),
            onPressed: () => _openInvoice(order.id),
            icon: const Icon(Icons.receipt_long_outlined),
            label: const Text(
              'Lihat / Unduh Invoice',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      );
    }

    if (actions.isEmpty) return const SizedBox.shrink();
    return Column(children: actions);
  }
}

class _TimelineEntry {
  const _TimelineEntry({
    required this.title,
    this.subtitle,
    this.time,
    this.isCompleted = false,
    this.isCurrent = false,
    this.isCancelled = false,
  });

  final String title;
  final String? subtitle;
  final String? time;
  final bool isCompleted;
  final bool isCurrent;
  final bool isCancelled;
}

