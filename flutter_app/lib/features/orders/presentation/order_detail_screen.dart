import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/core.dart';
import '../data/order_service.dart';
import '../data/orders_cubit.dart';
import 'order_widgets.dart';

class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({super.key, required this.order});
  final Order order;

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  late Order _order = widget.order;
  bool _busy = false;

  Future<void> _cancel() async {
    final ok = await confirmDialog(
      context,
      title: 'Cancel order?',
      message: 'This will cancel ${_order.orderNumber}. This cannot be undone.',
      confirm: 'Cancel order',
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      final updated = await context.read<OrderService>().cancel(_order.id);
      if (!mounted) return;
      setState(() => _order = updated);
      context.read<OrdersCubit>().load(silent: true);
      showSnack(context, 'Order cancelled');
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(_order.orderNumber)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Text(
                    'Placed ${shortDate(_order.createdAt)}',
                    style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  const Spacer(),
                  StatusChip(_order.status),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.payments_outlined,
                    size: 17,
                    color: Color(0xFF39A85A),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    'Payment',
                    style: TextStyle(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _order.isPaid ? 'Paid' : 'Pending',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color:
                          _order.isPaid
                              ? const Color(0xFF23814A)
                              : const Color(0xFFB56A16),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _order.paymentMethod.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: OrderTimeline(order: _order),
                ),
              ),
              if (_order.trackingNumber != null)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.local_shipping_outlined),
                    title: const Text('Tracking number'),
                    subtitle: SelectableText(_order.trackingNumber!),
                  ),
                ),
              const SizedBox(height: 8),
              Text('Items', style: theme.textTheme.titleMedium),
              const SizedBox(height: 6),
              OrderItemsCard(order: _order),
              const SizedBox(height: 8),
              AddressCard(address: _order.shippingAddress),
              const SizedBox(height: 8),
              OrderTotalsCard(order: _order),
              if (_order.canCustomerCancel) ...[
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _cancel,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  icon: const Icon(Icons.cancel_outlined),
                  label: const Text('Cancel order'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
