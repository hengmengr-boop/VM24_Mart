import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/localization/language_cubit.dart';
import '../../widgets/liquid_glass_nav_bar.dart';
import '../cart/cubit/cart_cubit.dart';
import '../cart/presentation/cart_screen.dart';
import '../catalog/presentation/home_screen.dart';
import '../profile/presentation/profile_screen.dart';
import '../wishlist/presentation/wishlist_cubit.dart';
import '../wishlist/presentation/wishlist_screen.dart';

/// Bottom-navigation shell for customers with custom Liquid Glass floating bar.
class CustomerShell extends StatefulWidget {
  const CustomerShell({super.key});

  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  int _index = 0;

  static const _pages = <Widget>[
    HomeScreen(),
    WishlistScreen(),
    CartScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    // Watch cart and wishlist cubits for live badge counts
    final cartCount = context.watch<CartCubit>().state.data?.itemsCount ?? 0;
    final wishlistCount =
        context.watch<WishlistCubit>().state.data?.length ?? 0;

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: IndexedStack(index: _index, children: _pages),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: LiquidGlassNavBar(
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              items: [
                LiquidGlassNavItem(
                  label: L10n.t(context, 'nav_home'),
                  icon: Icons.home_outlined,
                  selectedIcon: Icons.home_rounded,
                ),
                LiquidGlassNavItem(
                  label: L10n.t(context, 'nav_wishlist'),
                  icon: Icons.favorite_border_rounded,
                  selectedIcon: Icons.favorite_rounded,
                  badgeCount: wishlistCount,
                ),
                LiquidGlassNavItem(
                  label: L10n.t(context, 'nav_cart'),
                  icon: Icons.shopping_cart_outlined,
                  selectedIcon: Icons.shopping_cart_rounded,
                  badgeCount: cartCount,
                ),
                LiquidGlassNavItem(
                  label: L10n.t(context, 'nav_profile'),
                  icon: Icons.person_outline_rounded,
                  selectedIcon: Icons.person_rounded,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
