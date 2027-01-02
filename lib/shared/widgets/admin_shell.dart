import 'dart:async';

import 'package:flutter/material.dart';

import '../../common.dart';
import '../../core/constants/app_colors.dart';
import '../../f03_kategori.dart';
import '../../features/dashboard/pages/admin_dashboard_page.dart';
import '../../features/orders/models/admin_order_model.dart';
import '../../features/orders/pages/admin_orders_page.dart';
import '../../features/payments/payment_verification_page.dart';
import '../../features/products/pages/admin/admin_products_page.dart';

/// Bottom Navigation Bar Admin (desain Panel Admin NusaMart):
/// Dashboard • Produk • Verifikasi • Pesanan • Kategori
class AdminShell extends StatefulWidget {
  const AdminShell({
    super.key,
    this.initialIndex = 0, // Default ke tab Dashboard (F16)
  });

  final int initialIndex;

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  late int _currentIndex;
  String? _ordersInitialStatus;
  int _pendingVerificationCount = 0;
  bool _checkingPending = false;
  Timer? _badgeTimer;

  static const _tabs = [
    _AdminTabItem(
      label: 'Dashboard',
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard_rounded,
    ),
    _AdminTabItem(
      label: 'Produk',
      icon: Icons.inventory_2_outlined,
      activeIcon: Icons.inventory_2_rounded,
    ),
    _AdminTabItem(
      label: 'Verifikasi',
      icon: Icons.fact_check_outlined,
      activeIcon: Icons.fact_check_rounded,
    ),
    _AdminTabItem(
      label: 'Pesanan',
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long_rounded,
    ),
    _AdminTabItem(
      label: 'Kategori',
      icon: Icons.category_outlined,
      activeIcon: Icons.category_rounded,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _checkPendingVerifications();
    _badgeTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _checkPendingVerifications(),
    );
  }

  @override
  void dispose() {
    _badgeTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkPendingVerifications() async {
    if (_checkingPending) return;
    _checkingPending = true;
    try {
      final res = await api('GET', 'admin/payments?status=pending');
      final dynamic raw = res is Map && res.containsKey('data')
          ? res['data']
          : res;
      final count = raw is List ? raw.length : 0;
      if (mounted && count != _pendingVerificationCount) {
        setState(() => _pendingVerificationCount = count);
      }
    } catch (_) {
      // Coba lagi pada interval berikutnya.
    } finally {
      _checkingPending = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          AdminDashboardPage(
            onTapPendingVerification: () => setState(() => _currentIndex = 2),
            onTapReadyToShip: () => setState(() {
              _ordersInitialStatus = OrderStatus.diproses;
              _currentIndex = 3;
            }),
            onTapCompleted: () => setState(() {
              _ordersInitialStatus = OrderStatus.selesai;
              _currentIndex = 3;
            }),
            onTapCancelled: () => setState(() {
              _ordersInitialStatus = OrderStatus.dibatalkan;
              _currentIndex = 3;
            }),
          ),
          const AdminProductsPage(),
          const PaymentVerificationPage(),
          AdminOrdersPage(initialStatus: _ordersInitialStatus),
          const CategoryPage(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 60,
            child: Row(
              children: List.generate(_tabs.length, (index) {
                final tab = _tabs[index];
                final isActive = index == _currentIndex;

                return Expanded(
                  child: InkWell(
                    onTap: () {
                      setState(() => _currentIndex = index);
                      _checkPendingVerifications();
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        index == 2
                            ? Badge(
                                isLabelVisible: _pendingVerificationCount > 0,
                                backgroundColor: AppColors.danger,
                                label: Text(
                                  _pendingVerificationCount > 99
                                      ? '99+'
                                      : '$_pendingVerificationCount',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                  ),
                                ),
                                child: Icon(
                                  isActive ? tab.activeIcon : tab.icon,
                                  size: 22,
                                  color: isActive
                                      ? AppColors.primary
                                      : AppColors.textMuted,
                                ),
                              )
                            : Icon(
                                isActive ? tab.activeIcon : tab.icon,
                                size: 22,
                                color: isActive
                                    ? AppColors.primary
                                    : AppColors.textMuted,
                              ),
                        const SizedBox(height: 4),
                        Text(
                          tab.label,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: isActive
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isActive
                                ? AppColors.primary
                                : AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminTabItem {
  const _AdminTabItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });
  final String label;
  final IconData icon;
  final IconData activeIcon;
}
