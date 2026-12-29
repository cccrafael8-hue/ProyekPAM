import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../features/auth/auth_service.dart';
import '../../features/auth/login_page.dart';
import '../../features/cart/pages/cart_page.dart';
import '../../features/cart/providers/cart_provider.dart';
import '../../features/checkout/pages/checkout_page.dart';
import '../../features/orders/pages/customer_orders_page.dart';
import '../../features/products/pages/customer/catalog_page.dart';
import 'admin_shell.dart';

/// Bottom Navigation Bar Pelanggan (Desain NusaMart F02, F05, F07, F12):
/// Beranda • Katalog • Keranjang • Pesanan • Akun
class CustomerShell extends StatefulWidget {
  const CustomerShell({
    super.key,
    this.initialIndex = 1, // Default ke tab Katalog (F05)
  });

  final int initialIndex;

  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  void _switchTab(int index) {
    if (index == _currentIndex) return;
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          CatalogPage(
            startInPreviewMode: false,
            showBanner: true,
            onOpenCart: () => _switchTab(2),
          ),
          CatalogPage(
            startInPreviewMode: false,
            showBanner: false,
            onOpenCart: () => _switchTab(2),
          ),
          CartPage(
            onBrowseCatalog: () => _switchTab(1),
          ),
          const CustomerOrdersPage(),
          const _AccountPage(),
        ],
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: CartProvider.instance,
        builder: (context, _) {
          final cartCount = CartProvider.instance.itemCount;
          final labels = [
            'Beranda',
            'Katalog',
            cartCount > 0 ? 'Keranjang ($cartCount)' : 'Keranjang',
            'Pesanan',
            'Akun',
          ];

          return Container(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: 60,
                child: Row(
                  children: List.generate(labels.length, (index) {
                    final isActive = index == _currentIndex;
                    return Expanded(
                      child: InkWell(
                        onTap: () => _switchTab(index),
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
                              labels[index],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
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
          );
        },
      ),
    );
  }
}

class _AccountPage extends StatelessWidget {
  const _AccountPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Akun & Menu',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              _MenuTile(
                icon: Icons.shopping_cart_checkout_outlined,
                title: 'Checkout Pesanan (F08)',
                subtitle: 'Buka langsung halaman checkout',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => CheckoutPage(
                      cartItems: CartProvider.instance.toCheckoutItems(),
                      startInPreviewMode: false,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _MenuTile(
                icon: Icons.admin_panel_settings_outlined,
                title: 'Panel Admin (Kelola Produk F04)',
                subtitle: 'Beralih ke tampilan admin toko',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const AdminShell(initialIndex: 1),
                  ),
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton(
                  onPressed: () async {
                    await AuthService().logout();
                    if (!context.mounted) return;
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginPage()),
                      (_) => false,
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: const BorderSide(color: AppColors.danger),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Keluar',
                    style: TextStyle(fontWeight: FontWeight.w700),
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

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
