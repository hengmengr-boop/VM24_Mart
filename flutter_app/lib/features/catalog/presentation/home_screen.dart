import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/core.dart';
import '../../../core/localization/language_cubit.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../notifications/data/notifications_cubit.dart';
import '../../notifications/presentation/notifications_screen.dart';
import '../cubit/catalog_cubits.dart';
import 'momo_ai_dialog.dart';
import 'product_card.dart';
import 'product_detail_screen.dart';
import 'product_list_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthBloc b) => b.state.user);
    final firstName = (user?.name ?? '').split(' ').first;

    return BlocBuilder<HomeCubit, AsyncState<HomeData>>(
      builder: (context, state) {
        final data = state.data;
        if (data != null) {
          return SafeArea(
            child: RefreshIndicator(
              onRefresh: () => context.read<HomeCubit>().load(silent: true),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.asset(
                            'image/icons.jpg',
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'VM24 ONLINE MART',
                          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                letterSpacing: 1,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF143D2B),
                              ),
                        ),
                      ),
                      BlocBuilder<NotificationsCubit, List<NotificationItem>>(
                        builder: (context, notifications) {
                          final unread = notifications.where((n) => !n.isRead).length;
                          return IconButton.filledTonal(
                            tooltip: 'Notifications',
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                            ),
                            icon: unread > 0
                                ? Badge(
                                    label: Text('$unread', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10, color: Colors.white)),
                                    backgroundColor: const Color(0xFFE53935),
                                    child: const Icon(Icons.notifications_outlined),
                                  )
                                : const Icon(Icons.notifications_outlined),
                          );
                        },
                      ),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        tooltip: 'MOMO shopping guide',
                        onPressed: () => _openMomoGuide(context),
                        icon: const Icon(Icons.smart_toy_outlined),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${L10n.t(context, 'hello')}, $firstName 👋',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    L10n.t(context, 'shopping_subtitle'),
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    readOnly: true,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ProductListScreen(autofocusSearch: true)),
                    ),
                    decoration: InputDecoration(
                      hintText: L10n.t(context, 'search_hint'),
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Taobao-Inspired Smart Quick Action Grid
                  const _TaobaoQuickActions(),

                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF143D2B), Color(0xFF246340)],
                      ),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(0xFFC7F36A).withValues(alpha: .18),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: const Icon(
                            Icons.auto_awesome_rounded,
                            color: Color(0xFFC7F36A),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                L10n.t(context, 'fresh_deals'),
                                style: const TextStyle(
                                  color: Color(0xFFC7F36A),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.1,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                L10n.t(context, 'find_love'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                L10n.t(context, 'explore_picks'),
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Browse new picks',
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const ProductListScreen()),
                          ),
                          icon: const Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (data.featured.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _Banner(products: data.featured),
                  ],
                  const SizedBox(height: 20),
                  Text(L10n.t(context, 'shop_category'), style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 104,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      children: [
                        _CategoryCard(
                          label: L10n.t(context, 'all'),
                          imageUrl: 'image/shop-24.png',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const ProductListScreen()),
                          ),
                        ),
                        for (final c in data.categories)
                          _CategoryCard(
                            label: c.name,
                            imageUrl: (c.imageUrl != null && c.imageUrl!.trim().isNotEmpty && !c.imageUrl!.contains('unsplash'))
                                ? c.imageUrl!
                                : 'image/shop-24.png',
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => ProductListScreen(categoryId: c.id, title: c.name),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (data.featured.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(L10n.t(context, 'popular_arrivals'), style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    _ProductGrid(products: data.featured),
                  ],
                  if (data.latest.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(L10n.t(context, 'new_arrivals'), style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    _ProductGrid(products: data.latest),
                  ],
                  if (data.featured.isEmpty && data.latest.isEmpty) ...[
                    const SizedBox(height: 40),
                    const Center(
                      child: EmptyView(
                        icon: Icons.storefront_outlined,
                        title: 'No products yet',
                        subtitle: 'The store is being set up. Please check back soon.',
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }

        if (state.isLoading || state.status == Load.initial) {
          return const Center(child: CircularProgressIndicator());
        }

        return ErrorView(
          message: state.error ?? 'Failed to connect to server. Please check backend and login again.',
          onRetry: () => context.read<HomeCubit>().load(),
        );
      },
    );
  }
}

class _TaobaoQuickActions extends StatelessWidget {
  const _TaobaoQuickActions();

  @override
  Widget build(BuildContext context) {
    final isKhmer = context.watch<LanguageCubit>().state == AppLang.khmer;

    final actions = [
      _QuickActionItem(
        icon: Icons.local_fire_department_rounded,
        color: const Color(0xFFFF4D4F),
        labelKh: 'Flash Sale',
        labelEn: 'Flash Sale',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const ProductListScreen()),
        ),
      ),
      _QuickActionItem(
        icon: Icons.smart_toy_rounded,
        color: const Color(0xFF143D2B),
        labelKh: 'MOMO AI',
        labelEn: 'MOMO AI',
        onTap: () => showMomoAiDialog(context),
      ),
      _QuickActionItem(
        icon: Icons.confirmation_number_rounded,
        color: const Color(0xFFFF873D),
        labelKh: 'កូដបញ្ចុះតម្លៃ',
        labelEn: 'Coupons',
        onTap: () {
          showAnimatedMessageBox(
            context,
            title: 'VM24 Coupon Code',
            message: 'Use code "VM24" at checkout for 10% OFF!',
            type: MessageBoxType.success,
          );
        },
      ),
      _QuickActionItem(
        icon: Icons.local_shipping_rounded,
        color: const Color(0xFF1550A6),
        labelKh: 'ដឹកជញ្ជូន',
        labelEn: 'Express',
        onTap: () {
          showAnimatedMessageBox(
            context,
            title: 'Express Delivery',
            message: 'Free Express Shipping on orders over \$100!',
            type: MessageBoxType.info,
          );
        },
      ),
      _QuickActionItem(
        icon: Icons.emoji_events_rounded,
        color: const Color(0xFFFAAD14),
        labelKh: 'លក់ដាច់',
        labelEn: 'Top Rated',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const ProductListScreen()),
        ),
      ),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (final a in actions)
            GestureDetector(
              onTap: a.onTap,
              child: Column(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: a.color.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(a.icon, color: a.color, size: 22),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isKhmer ? a.labelKh : a.labelEn,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E2D24),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _QuickActionItem {
  const _QuickActionItem({
    required this.icon,
    required this.color,
    required this.labelKh,
    required this.labelEn,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String labelKh;
  final String labelEn;
  final VoidCallback onTap;
}

void _openMomoGuide(BuildContext context) {
  showMomoAiDialog(context);
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.label, required this.imageUrl, required this.onTap});
  final String label;
  final String imageUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isAsset = imageUrl.startsWith('image/') || imageUrl.startsWith('assets/');

    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(right: 14),
        child: Column(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
                border: Border.all(color: const Color(0xFF39A85A).withValues(alpha: 0.5), width: 2),
              ),
              child: ClipOval(
                child: isAsset
                    ? Image.asset(imageUrl, fit: BoxFit.cover)
                    : AppImage(url: imageUrl, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: 80,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E2D24),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductGrid extends StatelessWidget {
  const _ProductGrid({required this.products});
  final List<Product> products;

  @override
  Widget build(BuildContext context) => GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: products.length,
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 220, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.66),
        itemBuilder: (_, i) => ProductCard(product: products[i]),
      );
}

class _Banner extends StatefulWidget {
  const _Banner({required this.products});
  final List<Product> products;

  @override
  State<_Banner> createState() => _BannerState();
}

class _BannerState extends State<_Banner> {
  final _controller = PageController(viewportFraction: 0.92);
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 195,
          child: PageView.builder(
            controller: _controller,
            itemCount: widget.products.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (context, i) {
              final p = widget.products[i];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    onTap: () => openProduct(context, p.id),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        AppImage(url: p.mainImage),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              colors: [Colors.black87, Colors.transparent],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: SingleChildScrollView(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(L10n.t(context, 'featured_pick'), style: const TextStyle(color: Colors.white70, letterSpacing: 1.5, fontSize: 11)),
                                const SizedBox(height: 4),
                                SizedBox(
                                  width: 200,
                                  child: Text(p.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                                ),
                                const SizedBox(height: 6),
                                Text(money(p.finalPrice), style: const TextStyle(color: Colors.white, fontSize: 16)),
                                const SizedBox(height: 10),
                                FilledButton.tonal(
                                  onPressed: () => openProduct(context, p.id),
                                  style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
                                  child: Text(L10n.t(context, 'shop_now')),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < widget.products.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                height: 6,
                width: i == _index ? 18 : 6,
                decoration: BoxDecoration(
                  color: i == _index ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
