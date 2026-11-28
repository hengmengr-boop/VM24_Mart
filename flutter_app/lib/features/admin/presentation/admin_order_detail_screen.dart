import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/core.dart';
import '../../notifications/data/notifications_cubit.dart';
import '../../orders/presentation/order_widgets.dart';
import '../data/admin_service.dart';
import 'invoice_helper.dart';

class AdminOrderDetailScreen extends StatefulWidget {
  const AdminOrderDetailScreen({super.key, required this.order});
  final Order order;

  @override
  State<AdminOrderDetailScreen> createState() => _AdminOrderDetailScreenState();
}

class _AdminOrderDetailScreenState extends State<AdminOrderDetailScreen> {
  late final Order _order = widget.order;
  String? _next;
  final _note = TextEditingController();
  final _tracking = TextEditingController();
  bool _saving = false;

  List<String> get _allowed => orderTransitions[_order.status] ?? const [];

  @override
  void dispose() {
    _note.dispose();
    _tracking.dispose();
    super.dispose();
  }

  Future<void> _update() async {
    final status = _next;
    if (status == null) return;
    if (status == 'cancelled') {
      final ok = await confirmDialog(context,
          title: 'Cancel this order?', message: 'Stock will be returned to the shop. This cannot be undone.', confirm: 'Cancel order');
      if (!ok || !mounted) return;
    }
    setState(() => _saving = true);
    try {
      final updated = await context.read<AdminService>().updateOrderStatus(
            _order.id,
            status,
            note: _note.text.trim(),
            trackingNumber: _tracking.text.trim(),
          );
      if (!mounted) return;
      context.read<NotificationsCubit>().addNotification(
            titleKh: 'ការបញ្ជាទិញ #${updated.orderNumber} ត្រូវបានប្តូរស្ថានភាព!',
            titleEn: 'Order #${updated.orderNumber} Status Updated: ${updated.status.toUpperCase()}',
            bodyKh: 'ស្ថានភាពនៃការបញ្ជាទិញរបស់អ្នកត្រូវបានប្តូរទៅជា "${updated.status}"',
            bodyEn: 'Your order fulfillment status has been updated to "${updated.status}".',
            icon: Icons.sync_outlined,
            color: const Color(0xFF39A85A),
          );
      showSnack(context, 'Order marked as ${updated.status}');
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showSnack(context, e.message, error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final o = _order;
    return Scaffold(
      appBar: AppBar(
        title: Text(o.orderNumber),
        actions: [
          IconButton(
            tooltip: 'Print invoice',
            icon: const Icon(Icons.print_outlined),
            onPressed: () => InvoiceHelper.printInvoice(context, o),
          ),
          IconButton(
            tooltip: 'Download PDF invoice',
            icon: const Icon(Icons.picture_as_pdf_outlined),
            onPressed: () => InvoiceHelper.downloadPdf(context, o),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(children: [
                Text('Placed ${dateTime(o.createdAt)}', style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
                const Spacer(),
                StatusChip(o.status),
              ]),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: Text(o.customerName ?? 'Customer'),
                  subtitle: Text(o.customerEmail ?? ''),
                ),
              ),
              Card(child: Padding(padding: const EdgeInsets.all(16), child: OrderTimeline(order: o))),
              const SizedBox(height: 8),
              OrderItemsCard(order: o),
              const SizedBox(height: 8),
              AddressCard(address: o.shippingAddress),
              const SizedBox(height: 8),
              OrderTotalsCard(order: o),
              if (o.trackingNumber != null)
                Card(child: ListTile(leading: const Icon(Icons.local_shipping_outlined), title: const Text('Tracking number'), subtitle: SelectableText(o.trackingNumber!))),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Update fulfilment status', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 12),
                      if (_allowed.isEmpty)
                        Text('This order is ${o.status}. No further changes are possible.')
                      else ...[
                        Wrap(spacing: 8, children: [
                          for (final s in _allowed)
                            ChoiceChip(
                              label: Text('Mark as $s'),
                              selected: _next == s,
                              selectedColor: StatusChip.colorOf(s).withValues(alpha: 0.2),
                              onSelected: _saving ? null : (_) => setState(() => _next = s),
                            ),
                        ]),
                        const SizedBox(height: 12),
                        if (_next == 'shipped') ...[
                          TextField(
                            controller: _tracking,
                            decoration: const InputDecoration(labelText: 'Tracking number (optional)', border: OutlineInputBorder(), isDense: true),
                          ),
                          const SizedBox(height: 12),
                        ],
                        TextField(
                          controller: _note,
                          decoration: const InputDecoration(labelText: 'Note (optional)', border: OutlineInputBorder(), isDense: true),
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: (_next == null || _saving) ? null : _update,
                          child: _saving
                              ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Text('Update status'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
