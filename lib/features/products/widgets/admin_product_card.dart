import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/format_currency.dart';
import '../models/product_model.dart';

/// Kartu produk untuk layar Admin "Kelola Produk" (desain F04-03 NusaMart).
class AdminProductCard extends StatelessWidget {
  const AdminProductCard({
    super.key,
    required this.product,
    required this.onEdit,
    required this.onDeactivateOrDelete,
    required this.onActivate,
  });

  final ProductModel product;
  final VoidCallback onEdit;
  final VoidCallback onDeactivateOrDelete;
  final VoidCallback onActivate;

  @override
  Widget build(BuildContext context) {
    final subtitleText = product.hasOrders && product.isOutOfStock
        ? '${formatRupiah(product.price)} • Pernah dipesan'
        : '${formatRupiah(product.price)} • Berat ${product.weight}g';

    return Opacity(
      opacity: product.isActive ? 1.0 : 0.72,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.textPrimary.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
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
                        product.name,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitleText,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!product.isActive)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: AppColors.borderStrong),
                    ),
                    child: const Text(
                      'Nonaktif',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildStockBadge(),
                const Spacer(),
                if (product.isActive)
                  _ActionIconButton(
                    tooltip: product.hasOrders ? 'Nonaktifkan' : 'Hapus',
                    icon: product.hasOrders
                        ? Icons.visibility_off_outlined
                        : Icons.delete_outline_rounded,
                    color: product.hasOrders
                        ? AppColors.warning
                        : AppColors.danger,
                    bgColor: product.hasOrders
                        ? AppColors.warningSoft
                        : AppColors.dangerSoft,
                    onTap: onDeactivateOrDelete,
                  )
                else
                  _SmallPillButton(
                    label: 'Aktifkan',
                    onTap: onActivate,
                    backgroundColor: AppColors.primarySoft,
                    foregroundColor: AppColors.primary,
                    borderColor: Colors.transparent,
                  ),
                const SizedBox(width: 8),
                _SmallPillButton(
                  label: 'Edit',
                  onTap: onEdit,
                  backgroundColor: AppColors.surfaceMuted,
                  foregroundColor: AppColors.textPrimary,
                  borderColor: AppColors.borderStrong,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStockBadge() {
    if (product.isOutOfStock) {
      return _Badge(
        label: 'Stok Habis (0)',
        backgroundColor: AppColors.dangerSoft,
        foregroundColor: AppColors.danger,
      );
    }
    if (product.isLowStock) {
      return _Badge(
        label: 'Stok Menipis: ${product.stock}',
        backgroundColor: AppColors.warningSoft,
        foregroundColor: AppColors.warning,
      );
    }
    return _Badge(
      label: 'Stok: ${product.stock}',
      backgroundColor: AppColors.primarySoft,
      foregroundColor: AppColors.primary,
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: foregroundColor,
        ),
      ),
    );
  }
}

class _SmallPillButton extends StatelessWidget {
  const _SmallPillButton({
    required this.label,
    required this.onTap,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.borderColor,
  });

  final String label;
  final VoidCallback onTap;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: borderColor),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: foregroundColor,
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionIconButton extends StatelessWidget {
  const _ActionIconButton({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(icon, size: 17, color: color),
          ),
        ),
      ),
    );
  }
}

