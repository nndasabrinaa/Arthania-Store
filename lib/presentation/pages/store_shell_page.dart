import 'package:flutter/material.dart';

import '../../core/theme/arthania_theme.dart';
import '../../state/store_controller.dart';
import 'admin_dashboard_page.dart';
import 'cart_page.dart';
import 'catalog_page.dart';
import 'info_guidelines_page.dart';

class StoreShellPage extends StatefulWidget {
  const StoreShellPage({
    super.key,
    required this.controller,
    required this.onSignedOut,
    this.initialTabIndex = 0,
  });

  final StoreController controller;
  final VoidCallback onSignedOut;
  final int initialTabIndex;

  @override
  State<StoreShellPage> createState() => _StoreShellPageState();
}

class _StoreShellPageState extends State<StoreShellPage> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTabIndex.clamp(0, 2);
  }

  void _goToTab(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (_, _) {
        final isAdmin = widget.controller.currentUser?.isAdmin ?? false;
        final count = widget.controller.cartCount;

        return Scaffold(
          body: IndexedStack(
            index: _currentIndex,
            children: [
              CatalogPage(
                controller: widget.controller,
                onOpenCart: () => _goToTab(1),
              ),
              isAdmin
                  ? AdminDashboardPage(
                      controller: widget.controller,
                      initialTabIndex: 1,
                      showBackButton: false,
                    )
                  : CartPage(
                      controller: widget.controller,
                      onOrderCompleted: () => _goToTab(2),
                      onBrowseProducts: () => _goToTab(0),
                    ),
              InfoGuidelinesPage(
                controller: widget.controller,
                onSignedOut: widget.onSignedOut,
              ),
            ],
          ),
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              color: ArthaniaColors.softWhite,
              border: Border(
                top: BorderSide(color: ArthaniaColors.pastelPink, width: 1.2),
              ),
            ),
            child: BottomNavigationBar(
              currentIndex: _currentIndex,
              onTap: _goToTab,
              backgroundColor: ArthaniaColors.softWhite,
              selectedItemColor: ArthaniaColors.berry,
              unselectedItemColor: ArthaniaColors.cocoaMuted,
              elevation: 0,
              selectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
              unselectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 11.5,
              ),
              items: [
                const BottomNavigationBarItem(
                  icon: Icon(Icons.grid_view_rounded),
                  label: 'Produk',
                ),
                isAdmin
                    ? const BottomNavigationBarItem(
                        icon: Icon(Icons.inventory_2_outlined),
                        activeIcon: Icon(Icons.inventory_2_rounded),
                        label: 'Edit Stok',
                      )
                    : BottomNavigationBarItem(
                        icon: Badge(
                          isLabelVisible: count > 0,
                          backgroundColor: ArthaniaColors.rose,
                          label: Text(
                            '$count',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          child: const Icon(Icons.shopping_cart_outlined),
                        ),
                        activeIcon: Badge(
                          isLabelVisible: count > 0,
                          backgroundColor: ArthaniaColors.berry,
                          label: Text(
                            '$count',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          child: const Icon(Icons.shopping_cart_rounded),
                        ),
                        label: count > 0 ? 'Keranjang ($count)' : 'Keranjang',
                      ),
                const BottomNavigationBarItem(
                  icon: Icon(Icons.info_outline_rounded),
                  activeIcon: Icon(Icons.info_rounded),
                  label: 'Info',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
