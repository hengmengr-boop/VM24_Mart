import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/core.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/presentation/login_screen.dart';
import 'wishlist_cubit.dart';

/// Heart toggle used on product cards and the detail page.
class WishlistButton extends StatelessWidget {
  const WishlistButton({super.key, required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WishlistCubit, AsyncState<List<Product>>>(
      builder: (context, state) {
        final wished = context.read<WishlistCubit>().contains(product.id);
        return IconButton(
          visualDensity: VisualDensity.compact,
          style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.85)),
          tooltip: wished ? 'Remove from wishlist' : 'Add to wishlist',
          icon: Icon(wished ? Icons.favorite : Icons.favorite_border, color: wished ? Colors.red : Colors.black54, size: 20),
          onPressed: () async {
            final user = context.read<AuthBloc>().state.user;
            if (user == null) {
              showSnack(context, 'Please sign in to save wishlist items', error: true);
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LoginScreen()));
              return;
            }
            final err = await context.read<WishlistCubit>().toggle(product);
            if (err != null && context.mounted) showSnack(context, err, error: true);
          },
        );
      },
    );
  }
}
