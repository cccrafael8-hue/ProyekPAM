import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../f03_kategori.dart';
import '../../features/orders/pages/admin_orders_page.dart';
import '../../features/payments/payment_verification_page.dart';
import '../../features/products/pages/admin/admin_products_page.dart';

/// Bottom Navigation Bar Admin (desain Panel Admin NusaMart):
/// Dashboard • Produk • Verifikasi • Pesanan • Kategori
class AdminShell extends StatefulWidget {
  const AdminShell({
    super.key,
    this.initialIndex = 1, // Default ke tab Produk (F04)
  });

  final int initialIndex;

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  late int _currentIndex;

  static const _tabs = [
    _AdminTabItem(label: 'Dashboard'),
    _AdminTabItem(label: 'Produk'),
    _AdminTabItem(label: 'Verifikasi'),
    _AdminTabItem(label: 'Pesanan'),
    _AdminTabItem(label: 'Kategori'),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: const [
          _PlaceholderAdminPage(title: 'Dashboard Penjualan (F16)'),
          AdminProductsPage(),
          PaymentVerificationPage(),
          AdminOrdersPage(),
          CategoryPage(),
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
                    onTap: () => setState(() => _currentIndex = index),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: isActive
                                ? AppColors.primary
                                : AppColors.borderStrong,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(height: 6),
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
  const _AdminTabItem({required this.label});
  final String label;
}

class _PlaceholderAdminPage extends StatelessWidget {
  const _PlaceholderAdminPage({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
