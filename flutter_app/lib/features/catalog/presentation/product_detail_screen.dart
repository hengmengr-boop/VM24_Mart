import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/core.dart';
import '../../../core/models/review_model.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/presentation/login_screen.dart';
import '../../cart/cubit/cart_cubit.dart';
import '../../wishlist/presentation/wishlist_button.dart';
import '../data/catalog_service.dart';
import 'product_card.dart';

void openProduct(BuildContext context, String productId) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProductDetailScreen(productId: productId)));
}

class ProductDetailScreen extends StatelessWidget {
  const ProductDetailScreen({super.key, required this.productId});
  final String productId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (c) => AsyncCubit<ProductDetail>(() => c.read<CatalogService>().product(productId))..load(),
      child: Scaffold(
        appBar: AppBar(),
        body: BlocBuilder<AsyncCubit<ProductDetail>, AsyncState<ProductDetail>>(
          builder: (context, state) => AsyncView<ProductDetail>(
            state: state,
            onRetry: () => context.read<AsyncCubit<ProductDetail>>().load(),
            builder: (detail) => _DetailBody(detail: detail),
          ),
        ),
      ),
    );
  }
}

class _DetailBody extends StatefulWidget {
  const _DetailBody({required this.detail});
  final ProductDetail detail;

  @override
  State<_DetailBody> createState() => _DetailBodyState();
}

class _DetailBodyState extends State<_DetailBody> {
  Variant? _variant;
  int _qty = 1;
  bool _adding = false;
  List<ReviewModel> _reviews = [];
  bool _loadingReviews = true;

  Product get p => widget.detail.product;
  int get _stock => _variant?.stock ?? p.totalStock;

  @override
  void initState() {
    super.initState();
    if (p.hasVariants) {
      _variant = p.variants.firstWhere((v) => v.stock > 0, orElse: () => p.variants.first);
    }
    _fetchReviews();
  }

  Future<void> _fetchReviews() async {
    final service = context.read<CatalogService>();
    final list = await service.reviews(p.id);
    if (mounted) {
      setState(() {
        _reviews = list;
        _loadingReviews = false;
      });
    }
  }

  Future<void> _addToCart() async {
    if (p.hasVariants && _variant == null) {
      showSnack(context, 'Please choose an option', error: true);
      return;
    }
    setState(() => _adding = true);
    final err = await context.read<CartCubit>().add(p.id, variantId: _variant?.id, quantity: _qty);
    if (!mounted) return;
    setState(() => _adding = false);
    showSnack(context, err ?? 'Added to cart', error: err != null);
  }

  void _showAddReviewDialog() {
    final user = context.read<AuthBloc>().state.user;
    if (user == null) {
      showSnack(context, 'Please sign in to write a review', error: true);
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LoginScreen()));
      return;
    }

    int rating = 5;
    final commentCtrl = TextEditingController();
    final catalogService = context.read<CatalogService>();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Write a Review'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Rating (1 to 5 stars):'),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      icon: Icon(
                        i <= rating ? Icons.star_rounded : Icons.star_border_rounded,
                        color: Colors.amber,
                        size: 32,
                      ),
                      onPressed: () => setDialogState(() => rating = i),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: commentCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Your review comment',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                if (commentCtrl.text.trim().isEmpty) {
                  showSnack(context, 'Please write a comment', error: true);
                  return;
                }
                Navigator.pop(ctx);
                try {
                  await catalogService.addReview(p.id, rating, commentCtrl.text.trim());
                  _fetchReviews();
                  if (!mounted) return;
                  showSnack(context, 'Review submitted successfully!');
                } catch (_) {
                  if (!mounted) return;
                  showSnack(context, 'Failed to submit review', error: true);
                }
              },
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final price = p.priceFor(_variant);
    final showStrike = p.hasDiscount && _variant?.price == null;

    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (p.brand != null && p.brand!.isNotEmpty)
          Text(p.brand!.toUpperCase(), style: TextStyle(color: theme.colorScheme.primary, letterSpacing: 1.2, fontSize: 12)),
        const SizedBox(height: 4),
        Text(p.name, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Row(children: [
          const Icon(Icons.star_rounded, color: Colors.amber, size: 20),
          const SizedBox(width: 4),
          Text('${p.ratingAverage.toStringAsFixed(1)} (${p.ratingCount} reviews)', style: const TextStyle(fontWeight: FontWeight.bold)),
        ]),
        const SizedBox(height: 12),
        Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 10, children: [
          Text(money(price),
              style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.primary)),
          if (showStrike)
            Text(money(p.price), style: const TextStyle(decoration: TextDecoration.lineThrough, color: Colors.grey, fontSize: 16)),
          if (showStrike)
            Chip(
                label: Text('-${p.discountPercent}%', style: const TextStyle(color: Colors.white, fontSize: 12)),
                backgroundColor: Colors.red,
                visualDensity: VisualDensity.compact),
        ]),
        const SizedBox(height: 8),
        Text(
          _stock <= 0 ? 'Out of stock' : (_stock <= 5 ? 'Only $_stock left' : 'In stock'),
          style: TextStyle(color: _stock <= 0 ? theme.colorScheme.error : (_stock <= 5 ? Colors.orange.shade800 : Colors.green.shade700), fontWeight: FontWeight.w600),
        ),
        if (p.hasVariants) ...[
          const SizedBox(height: 16),
          const Text('Options', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final v in p.variants)
              ChoiceChip(
                label: Text(v.stock > 0 ? v.label : '${v.label} (sold out)'),
                selected: _variant?.id == v.id,
                onSelected: v.stock > 0 ? (_) => setState(() { _variant = v; _qty = 1; }) : null,
              ),
          ]),
        ],
        const SizedBox(height: 16),
        Row(children: [
          const Text('Quantity', style: TextStyle(fontWeight: FontWeight.w600)),
          const Spacer(),
          IconButton.outlined(onPressed: _qty > 1 ? () => setState(() => _qty--) : null, icon: const Icon(Icons.remove)),
          SizedBox(width: 40, child: Text('$_qty', textAlign: TextAlign.center, style: theme.textTheme.titleMedium)),
          IconButton.outlined(onPressed: _qty < _stock ? () => setState(() => _qty++) : null, icon: const Icon(Icons.add)),
        ]),
        const SizedBox(height: 16),
        const Text('Description', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Text(p.description),
      ],
    );

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: LayoutBuilder(
                  builder: (context, box) {
                    final wide = box.maxWidth >= 720;
                    final gallery = _Gallery(images: p.images);
                    return Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (wide)
                            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Expanded(child: gallery),
                              const SizedBox(width: 24),
                              Expanded(child: info),
                            ])
                          else ...[gallery, const SizedBox(height: 16), info],

                          const SizedBox(height: 32),
                          Row(
                            children: [
                              Text('Customer Reviews', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                              const Spacer(),
                              OutlinedButton.icon(
                                onPressed: _showAddReviewDialog,
                                icon: const Icon(Icons.rate_review_outlined, size: 18),
                                label: const Text('Write a review'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (_loadingReviews)
                            const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
                          else if (_reviews.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Text('No reviews yet. Be the first to review this product!', style: TextStyle(color: Colors.grey)),
                            )
                          else
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: _reviews.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 10),
                              itemBuilder: (_, i) {
                                final r = _reviews[i];
                                return Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(r.userName, style: const TextStyle(fontWeight: FontWeight.bold)),
                                            const Spacer(),
                                            Row(
                                              children: [
                                                for (var s = 1; s <= 5; s++)
                                                  Icon(
                                                    s <= r.rating ? Icons.star_rounded : Icons.star_border_rounded,
                                                    color: Colors.amber,
                                                    size: 16,
                                                  ),
                                              ],
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(r.comment),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),

                          if (widget.detail.related.isNotEmpty) ...[
                            const SizedBox(height: 32),
                            Text('You may also like', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 250,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: widget.detail.related.length,
                                separatorBuilder: (_, __) => const SizedBox(width: 12),
                                itemBuilder: (_, i) => SizedBox(width: 165, child: ProductCard(product: widget.detail.related[i])),
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(children: [
              WishlistButton(product: p),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: (_stock <= 0 || _adding) ? null : _addToCart,
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  icon: _adding
                      ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.add_shopping_cart),
                  label: Text(_stock <= 0 ? 'Out of stock' : 'Add to cart · ${money(price * _qty)}'),
                ),
              ),
            ]),
          ),
        ),
      ],
    );
  }
}

class _Gallery extends StatefulWidget {
  const _Gallery({required this.images});
  final List<ProductImage> images;

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final images = widget.images;
    return AspectRatio(
      aspectRatio: 1,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: images.isEmpty
            ? const AppImage()
            : Stack(
                fit: StackFit.expand,
                children: [
                  PageView.builder(
                    itemCount: images.length,
                    onPageChanged: (i) => setState(() => _index = i),
                    itemBuilder: (_, i) => AppImage(url: images[i].url),
                  ),
                  if (images.length > 1)
                    Positioned(
                      bottom: 10,
                      left: 0,
                      right: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < images.length; i++)
                            Container(
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: i == _index ? 16 : 6,
                              height: 6,
                              decoration: BoxDecoration(
                                  color: i == _index ? Colors.white : Colors.white54, borderRadius: BorderRadius.circular(3)),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
