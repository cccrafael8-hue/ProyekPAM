import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../models/admin_order_model.dart';

/// Chip berwarna untuk status pesanan (F11).
class OrderStatusChip extends StatelessWidget {
  const OrderStatusChip({super.key, required this.status, this.label});

  final String status;
  final String? label;

  (Color, Color) get _colors {
    switch (status) {
      case OrderStatus.menungguPembayaran:
        return (AppColors.warningSoft, AppColors.warning);
      case OrderStatus.menungguVerifikasi:
        return (AppColors.warningSoft, AppColors.warning);
      case OrderStatus.diproses:
        return (AppColors.primarySoft, AppColors.primary);
      case OrderStatus.dikirim:
        return (const Color(0xFFDBEAFE), const Color(0xFF1D4ED8));
      case OrderStatus.selesai:
        return (AppColors.successSoft, AppColors.success);
      case OrderStatus.dibatalkan:
        return (AppColors.dangerSoft, AppColors.danger);
      default:
        return (AppColors.surfaceMuted, AppColors.textSecondary);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = _colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label ?? OrderStatus.label(status),
        style: TextStyle(
          color: foreground,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
