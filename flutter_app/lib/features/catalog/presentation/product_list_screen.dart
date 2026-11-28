import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/core.dart';
import '../cubit/catalog_cubits.dart';
import '../data/catalog_service.dart';
import 'product_card.dart';

/// Search + filter + infinite scroll list. Used for "All", a category, and search.
class ProductListScreen extends StatelessWidget {
  const ProductListScreen({super.key, this.categoryId, this.title, this.autofocusSearch = false});

  final String? categoryId;
  final String? title;
  final bool autofocusSearch;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (c) => PagedCubit<Product>(
        (q) => c.read<CatalogService>().products(q),
        limit: 12,
        query: {if (categoryId != null) 'category': categoryId},
      )..refresh(),
      child: _ListView(categoryId: categoryId, title: title, autofocus: autofocusSearch),
    );
  }
}

class _FilterResult {
  const _FilterResult(this.category, this.filters);
  final String? category;
  final Map<String, dynamic> filters;
}

class _ListView extends StatefulWidget {
  const _ListView({this.categoryId, this.title, required this.autofocus});
  final String? categoryId;
  final String? title;
  final bool autofocus;

  @override
  State<_ListView> createState() => _ListViewState();
}

class _ListViewState extends State<_ListView> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  final _debounce = Debouncer();

  String? _category;
  Map<String, dynamic> _filters = {};

  @override
  void initState() {
    super.initState();
    _category = widget.categoryId;
    _scroll.addListener(() {
      if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 300) {
        context.read<PagedCubit<Product>>().loadMore();
      }
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    _debounce.dispose();
    super.dispose();
  }

  Map<String, dynamic> _query() => {
        if (_search.text.trim().isNotEmpty) 'q': _search.text.trim(),
        if (_category != null) 'category': _category,
        ..._filters,
      };

  void _apply() => context.read<PagedCubit<Product>>().setQuery(_query());

  Future<void> _openFilters() async {
    final categories = context.read<CategoriesCubit>().state.data ?? const <Category>[];
    final result = await showModalBottomSheet<_FilterResult>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FilterSheet(categories: categories, category: _category, filters: _filters),
    );
    if (result != null) {
      setState(() {
        _category = result.category;
        _filters = result.filters;
      });
      _apply();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _search,
          autofocus: widget.autofocus,
          textInputAction: TextInputAction.search,
          onChanged: (_) => _debounce.run(_apply),
          onSubmitted: (_) => _apply(),
          decoration: InputDecoration(
            hintText: widget.title != null ? 'Search in ${widget.title}' : 'Search products',
            border: InputBorder.none,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Filters',
            icon: Badge(isLabelVisible: _filters.isNotEmpty, smallSize: 8, child: const Icon(Icons.tune)),
            onPressed: _openFilters,
          ),
        ],
      ),
      body: BlocBuilder<PagedCubit<Product>, PagedState<Product>>(
        builder: (context, state) {
          if (state.items.isEmpty && state.isLoading) return const LoadingView();
          if (state.items.isEmpty && state.error != null) {
            return ErrorView(message: state.error!, onRetry: () => context.read<PagedCubit<Product>>().refresh());
          }
          if (state.items.isEmpty) {
            return const EmptyView(
                icon: Icons.search_off, title: 'No products found', subtitle: 'Try a different search or change the filters.');
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('${state.total} products', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                ),
              ),
              Expanded(
                child: GridView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 220, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.66),
                  itemCount: state.items.length + (state.isLoading ? 1 : 0),
                  itemBuilder: (_, i) => i >= state.items.length
                      ? const Center(child: CircularProgressIndicator())
                      : ProductCard(product: state.items[i]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.categories, required this.category, required this.filters});
  final List<Category> categories;
  final String? category;
  final Map<String, dynamic> filters;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late String? _category = widget.category;
  late String? _sort = widget.filters['sort'] as String?;
  late double? _rating = widget.filters['rating'] == null ? null : double.tryParse('${widget.filters['rating']}');
  late bool _inStock = widget.filters['inStock'] == 'true';
  late final _min = TextEditingController(text: '${widget.filters['minPrice'] ?? ''}');
  late final _max = TextEditingController(text: '${widget.filters['maxPrice'] ?? ''}');

  static const _sorts = {
    'newest': 'Newest',
    'price_asc': 'Price: low to high',
    'price_desc': 'Price: high to low',
    'rating': 'Top rated',
  };

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  void _apply() {
    Navigator.pop(
      context,
      _FilterResult(_category, {
        if (_sort != null) 'sort': _sort,
        if (_min.text.trim().isNotEmpty) 'minPrice': _min.text.trim(),
        if (_max.text.trim().isNotEmpty) 'maxPrice': _max.text.trim(),
        if (_rating != null) 'rating': _rating,
        if (_inStock) 'inStock': 'true',
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final flat = <Category>[for (final c in widget.categories) ...[c, ...c.children]];
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Filters', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            const Text('Sort by', style: TextStyle(fontWeight: FontWeight.w600)),
            Wrap(spacing: 8, children: [
              for (final e in _sorts.entries)
                ChoiceChip(label: Text(e.value), selected: _sort == e.key, onSelected: (_) => setState(() => _sort = e.key)),
            ]),
            const SizedBox(height: 16),
            if (flat.isNotEmpty) ...[
              const Text('Category', style: TextStyle(fontWeight: FontWeight.w600)),
              Wrap(spacing: 8, children: [
                ChoiceChip(label: const Text('All'), selected: _category == null, onSelected: (_) => setState(() => _category = null)),
                for (final c in flat)
                  ChoiceChip(
                    label: Text(c.isRoot ? c.name : '– ${c.name}'),
                    selected: _category == c.id,
                    onSelected: (_) => setState(() => _category = c.id),
                  ),
              ]),
              const SizedBox(height: 16),
            ],
            const Text('Price range', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: TextField(
                    controller: _min,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Min', prefixText: '\$ ', border: OutlineInputBorder())),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                    controller: _max,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Max', prefixText: '\$ ', border: OutlineInputBorder())),
              ),
            ]),
            const SizedBox(height: 16),
            const Text('Minimum rating', style: TextStyle(fontWeight: FontWeight.w600)),
            Wrap(spacing: 8, children: [
              ChoiceChip(label: const Text('Any'), selected: _rating == null, onSelected: (_) => setState(() => _rating = null)),
              for (final r in [3.0, 4.0])
                ChoiceChip(label: Text('$r+ ★'), selected: _rating == r, onSelected: (_) => setState(() => _rating = r)),
            ]),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('In stock only'),
              value: _inStock,
              onChanged: (v) => setState(() => _inStock = v),
            ),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context, const _FilterResult(null, {})),
                  child: const Text('Reset'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: FilledButton(onPressed: _apply, child: const Text('Apply'))),
            ]),
          ],
        ),
      ),
    );
  }
}
