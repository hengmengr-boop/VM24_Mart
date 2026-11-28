import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/core.dart';
import '../data/admin_service.dart';
import 'admin_widgets.dart';
import 'product_form_screen.dart';

class AdminProductsScreen extends StatelessWidget {
  const AdminProductsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create:
          (c) => PagedCubit<Product>(
            (q) => c.read<AdminService>().products(q),
            limit: 10,
          )..refresh(),
      child: const _View(),
    );
  }
}

class _View extends StatelessWidget {
  const _View();

  Future<void> _openForm(BuildContext context, [Product? product]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ProductFormScreen(product: product)),
    );
    if (saved == true && context.mounted) {
      context.read<PagedCubit<Product>>().reloadCurrent();
    }
  }

  Future<void> _delete(BuildContext context, Product p) async {
    final ok = await confirmDialog(
      context,
      title: 'Delete product?',
      message: '"${p.name}" and its images will be permanently deleted.',
      confirm: 'Delete',
    );
    if (!ok || !context.mounted) return;
    final cubit = context.read<PagedCubit<Product>>();
    final state = cubit.state;
    try {
      await context.read<AdminService>().deleteProduct(p.id);
      if (!context.mounted) return;
      showSnack(context, 'Product deleted');
      cubit.loadPage(
        state.items.length == 1 && state.page > 1 ? state.page - 1 : state.page,
      );
    } on ApiException catch (e) {
      if (context.mounted) showSnack(context, e.message, error: true);
    }
  }

  Future<void> _adjustStock(BuildContext context, Product product) async {
    if (product.hasVariants) {
      showSnack(
        context,
        'Open Edit to adjust individual variant stock. Changes are recorded in stock history.',
      );
      await _openForm(context, product);
      return;
    }

    final quantity = TextEditingController(text: '1');
    final reason = TextEditingController(text: 'Stock count correction');
    var direction = 'Stock in';
    final adjustment = await showDialog<Map<String, dynamic>>(
      context: context,
      builder:
          (dialogContext) => StatefulBuilder(
            builder:
                (dialogContext, setDialogState) => AlertDialog(
                  title: Text('Adjust ${product.name}'),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Current stock: ${product.stock}',
                        style: TextStyle(
                          color:
                              Theme.of(
                                dialogContext,
                              ).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: direction,
                        decoration: const InputDecoration(
                          labelText: 'Adjustment',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Stock in',
                            child: Text('Stock in (+)'),
                          ),
                          DropdownMenuItem(
                            value: 'Stock out',
                            child: Text('Stock out (−)'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setDialogState(() => direction = value);
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: quantity,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Quantity',
                          prefixIcon: Icon(Icons.numbers),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: reason,
                        maxLength: 160,
                        decoration: const InputDecoration(
                          labelText: 'Reason',
                          prefixIcon: Icon(Icons.edit_note),
                        ),
                      ),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () {
                        final qty = int.tryParse(quantity.text.trim());
                        if (qty == null ||
                            qty < 1 ||
                            reason.text.trim().isEmpty) {
                          return;
                        }
                        Navigator.pop(dialogContext, {
                          'delta': direction == 'Stock in' ? qty : -qty,
                          'reason': reason.text.trim(),
                        });
                      },
                      child: const Text('Save adjustment'),
                    ),
                  ],
                ),
          ),
    );
    quantity.dispose();
    reason.dispose();
    if (adjustment == null || !context.mounted) return;

    final delta = adjustment['delta'] as int;
    final newStock = product.stock + delta;
    if (newStock < 0) {
      showSnack(
        context,
        'Stock out quantity cannot exceed current stock.',
        error: true,
      );
      return;
    }
    try {
      await context.read<AdminService>().updateProduct(product.id, {
        'stock': newStock,
        'stockMovementReason': adjustment['reason'],
      });
      if (!context.mounted) return;
      context.read<PagedCubit<Product>>().reloadCurrent();
      showSnack(context, 'Stock updated and recorded in history.');
    } on ApiException catch (e) {
      if (context.mounted) showSnack(context, e.message, error: true);
    }
  }

  Future<void> _showStockHistory(
    BuildContext context,
  ) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder:
        (sheetContext) => SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * .78,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Inventory history',
                  style: Theme.of(
                    sheetContext,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  'Audited stock movements across orders and manual adjustments.',
                  style: TextStyle(
                    color: Theme.of(sheetContext).colorScheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: FutureBuilder<List<Map<String, dynamic>>>(
                    future: context.read<AdminService>().stockMovements(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError) {
                        return const Center(
                          child: Text('Could not load inventory history.'),
                        );
                      }
                      final movements =
                          snapshot.data ?? const <Map<String, dynamic>>[];
                      if (movements.isEmpty) {
                        return const Center(
                          child: Text('No stock movements recorded yet.'),
                        );
                      }
                      return ListView.separated(
                        itemCount: movements.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final movement = movements[index];
                          final product = asMap(movement['product']);
                          final staff = asMap(movement['staff']);
                          final quantity =
                              (movement['quantity'] as num?)?.toInt() ?? 0;
                          final createdAt = DateTime.tryParse(
                            movement['createdAt']?.toString() ?? '',
                          );
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              backgroundColor:
                                  quantity >= 0
                                      ? const Color(0xFFEAF6ED)
                                      : const Color(0xFFFFF0EB),
                              child: Icon(
                                quantity >= 0
                                    ? Icons.south_west_rounded
                                    : Icons.north_east_rounded,
                                color:
                                    quantity >= 0
                                        ? const Color(0xFF23814A)
                                        : const Color(0xFFB54708),
                                size: 18,
                              ),
                            ),
                            title: Text(
                              product['name']?.toString() ?? 'Product',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              '${movement['reason'] ?? movement['type'] ?? 'Stock movement'}\n${staff['name'] ?? 'Staff'} · ${dateTime(createdAt)}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: Text(
                              '${quantity > 0 ? '+' : ''}$quantity',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color:
                                    quantity >= 0
                                        ? const Color(0xFF23814A)
                                        : const Color(0xFFB54708),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: SearchField(
                  hint: 'Search products by name, brand or tag',
                  onChanged:
                      (q) => context.read<PagedCubit<Product>>().setQuery({
                        if (q.isNotEmpty) 'q': q,
                      }),
                ),
              ),
              const SizedBox(width: 12),
              IconButton.filledTonal(
                tooltip: 'Inventory history',
                onPressed: () => _showStockHistory(context),
                icon: const Icon(Icons.history_rounded),
              ),
              const SizedBox(width: 6),
              FilledButton.icon(
                onPressed: () => _openForm(context),
                icon: const Icon(Icons.add),
                label: const Text('Add product'),
              ),
            ],
          ),
        ),
        Expanded(
          child: PagedTable<Product>(
            emptyTitle: 'No products found',
            emptyIcon: Icons.inventory_2_outlined,
            builder:
                (items) => DataTable(
                  columns: const [
                    DataColumn(label: Text('Product')),
                    DataColumn(label: Text('Category')),
                    DataColumn(label: Text('Price'), numeric: true),
                    DataColumn(label: Text('Stock'), numeric: true),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rows: [
                    for (final p in items)
                      DataRow(
                        cells: [
                          DataCell(
                            Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: AppImage(
                                    url: p.mainImage,
                                    width: 44,
                                    height: 44,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 240,
                                  ),
                                  child: Text(
                                    p.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (p.isFeatured)
                                  const Padding(
                                    padding: EdgeInsets.only(left: 6),
                                    child: Icon(
                                      Icons.star,
                                      size: 16,
                                      color: Colors.amber,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          DataCell(
                            Text(
                              [p.category?.name, p.subCategory?.name]
                                  .whereType<String>()
                                  .where((s) => s.isNotEmpty)
                                  .join(' › '),
                            ),
                          ),
                          DataCell(Text(money(p.finalPrice))),
                          DataCell(
                            Text(
                              '${p.totalStock}',
                              style: TextStyle(
                                color:
                                    p.isLowStock
                                        ? theme.colorScheme.error
                                        : null,
                                fontWeight:
                                    p.isLowStock ? FontWeight.bold : null,
                              ),
                            ),
                          ),
                          DataCell(
                            Chip(
                              label: Text(
                                p.isActive ? 'Active' : 'Hidden',
                                style: const TextStyle(fontSize: 12),
                              ),
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                          DataCell(
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Adjust stock',
                                  icon: const Icon(Icons.tune_rounded),
                                  onPressed: () => _adjustStock(context, p),
                                ),
                                IconButton(
                                  tooltip: 'Edit',
                                  icon: const Icon(Icons.edit_outlined),
                                  onPressed: () => _openForm(context, p),
                                ),
                                IconButton(
                                  tooltip: 'Delete',
                                  icon: Icon(
                                    Icons.delete_outline,
                                    color: theme.colorScheme.error,
                                  ),
                                  onPressed: () => _delete(context, p),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
          ),
        ),
      ],
    );
  }
}
