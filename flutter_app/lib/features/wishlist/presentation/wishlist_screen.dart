import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/core.dart';
import '../../../core/localization/language_cubit.dart';
import '../../catalog/presentation/product_card.dart';
import 'wishlist_cubit.dart';

class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(L10n.t(context, 'my_wishlist'), style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
          ),
          Expanded(
            child: BlocBuilder<WishlistCubit, AsyncState<List<Product>>>(
              builder: (context, state) => AsyncView<List<Product>>(
                state: state,
                onRetry: () => context.read<WishlistCubit>().load(),
                builder: (products) {
                  if (products.isEmpty) {
                    return EmptyView(
                      icon: Icons.favorite_border,
                      title: L10n.t(context, 'empty_wishlist'),
                      subtitle: L10n.t(context, 'empty_wishlist_sub'),
                    );
                  }
                  return RefreshIndicator(
                    onRefresh: () => context.read<WishlistCubit>().load(silent: true),
                    child: GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 220, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.66),
                      itemCount: products.length,
                      itemBuilder: (_, i) => ProductCard(product: products[i]),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
