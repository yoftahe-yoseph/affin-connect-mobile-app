import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import 'cart_screen.dart';
import 'discover_shops_screen.dart';
import 'home_screen.dart';
import 'more_screen.dart';

/// Customer & Verified Seller bottom-navigation shell.
/// Admin portal is strictly separated into the Web Admin Control System.
class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _tabIndex = 0;
  String? _discoverCategory;

  void _openDiscover([String? categorySlug]) {
    setState(() {
      _discoverCategory = categorySlug ?? 'all';
      _tabIndex = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final cartCount = state.cartItemCount;

    final screens = [
      HomeScreen(onOpenDiscover: _openDiscover),
      DiscoverShopsScreen(initialCategory: _discoverCategory),
      const CartScreen(),
      const MoreScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _tabIndex, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: state.t('navHome'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.storefront_outlined),
            selectedIcon: const Icon(Icons.storefront_rounded),
            label: state.t('navDiscoverShops'),
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: cartCount > 0,
              label: Text('$cartCount'),
              child: const Icon(Icons.shopping_bag_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: cartCount > 0,
              label: Text('$cartCount'),
              child: const Icon(Icons.shopping_bag_rounded),
            ),
            label: state.t('navCart'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.menu_rounded),
            selectedIcon: const Icon(Icons.menu_open_rounded),
            label: state.t('navMore'),
          ),
        ],
      ),
    );
  }
}
