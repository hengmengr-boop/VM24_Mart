import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/core.dart';
import '../../../core/localization/language_cubit.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/presentation/login_screen.dart';
import '../cubit/cart_cubit.dart';
import 'checkout_screen.dart';

Future<void> _act(BuildContext context, Future<String?> action) async {
  final err = await action;
  if (err != null && context.mounted) showSnack(context, err, error: true);
}

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Text(L10n.t(context, 'my_cart'), style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                const Spacer(),
                BlocBuilder<CartCubit, AsyncState<Cart>>(
                  builder: (context, state) {
                    final cart = state.data;
                    if (cart == null || cart.isEmpty) return const SizedBox.shrink();
                    return TextButton(
                      onPressed: () async {
                        final ok = await confirmDialog(context, title: 'Clear cart?', message: 'Remove all items from your cart?', confirm: 'Clear');
                        if (ok && context.mounted) _act(context, context.read<CartCubit>().clear());
                      },
                      child: Text(L10n.t(context, 'clear')),
                    );
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: BlocBuilder<CartCubit, AsyncState<Cart>>(
              builder: (context, state) => AsyncView<Cart>(
                state: state,
                onRetry: () => context.read<CartCubit>().load(),
                builder: (cart) => cart.isEmpty
                    ? EmptyView(
                        icon: Icons.shopping_cart_outlined,
                        title: L10n.t(context, 'empty_cart'),
                        subtitle: L10n.t(context, 'empty_cart_sub'))
                    : _CartBody(cart: cart),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CartBody extends StatelessWidget {
  const _CartBody({required this.cart});
  final Cart cart;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => context.read<CartCubit>().load(silent: true),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: cart.items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _CartTile(item: cart.items[i]),
            ),
          ),
        ),
        _Summary(cart: cart),
      ],
    );
  }
}

class _CartTile extends StatelessWidget {
  const _CartTile({required this.item});
  final CartItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cubit = context.read<CartCubit>();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            ClipRRect(borderRadius: BorderRadius.circular(10), child: AppImage(url: item.image, width: 76, height: 76)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                  if (item.variantLabel != null && item.variantLabel!.isNotEmpty)
                    Text(item.variantLabel!, style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 12)),
                  const SizedBox(height: 4),
                  if (item.available)
                    Text(money(item.unitPrice), style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold))
                  else
                    Text(item.message ?? 'Unavailable', style: TextStyle(color: theme.colorScheme.error, fontSize: 12)),
                ],
              ),
            ),
            Column(
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Remove',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _act(context, cubit.remove(item.id)),
                ),
                Row(
                  children: [
                    IconButton.outlined(
                      visualDensity: VisualDensity.compact,
                      onPressed: item.quantity > 1 ? () => _act(context, cubit.setQuantity(item.id, item.quantity - 1)) : null,
                      icon: const Icon(Icons.remove, size: 16),
                    ),
                    SizedBox(width: 28, child: Text('${item.quantity}', textAlign: TextAlign.center)),
                    IconButton.outlined(
                      visualDensity: VisualDensity.compact,
                      onPressed: item.quantity < item.stock ? () => _act(context, cubit.setQuantity(item.id, item.quantity + 1)) : null,
                      icon: const Icon(Icons.add, size: 16),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.cart});
  final Cart cart;

  Widget _row(BuildContext context, String label, String value, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          Text(label, style: TextStyle(fontWeight: bold ? FontWeight.bold : null)),
          const Spacer(),
          Text(value, style: TextStyle(fontWeight: bold ? FontWeight.bold : null, fontSize: bold ? 18 : null)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 8,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _row(context, '${L10n.t(context, 'subtotal')} (${cart.itemsCount} items)', money(cart.subtotal)),
              _row(context, L10n.t(context, 'shipping'), cart.shippingPrice == 0 ? L10n.t(context, 'free') : money(cart.shippingPrice)),
              if (cart.taxPrice > 0) _row(context, L10n.t(context, 'tax'), money(cart.taxPrice)),
              const Divider(),
              _row(context, L10n.t(context, 'total'), money(cart.total), bold: true),
              if (cart.hasUnavailable)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('Remove unavailable items to continue.', style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: cart.hasUnavailable
                    ? null
                    : () {
                        final user = context.read<AuthBloc>().state.user;
                        if (user == null) {
                          showSnack(context, 'Please sign in to proceed to checkout', error: true);
                          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LoginScreen()));
                        } else {
                          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CheckoutScreen()));
                        }
                      },
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                child: Text(L10n.t(context, 'proceed_checkout')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
