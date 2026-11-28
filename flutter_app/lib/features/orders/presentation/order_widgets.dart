import 'package:flutter/material.dart';

import '../../../core/core.dart';

/// Shared by the customer order screen and the admin order screen.
class OrderItemsCard extends StatelessWidget {
  const OrderItemsCard({super.key, required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            for (final i in order.items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    ClipRRect(borderRadius: BorderRadius.circular(8), child: AppImage(url: i.image, width: 56, height: 56)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(i.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                          if (i.variantLabel != null) Text(i.variantLabel!, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                          Text('${i.quantity} × ${money(i.price)}', style: const TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                    Text(money(i.lineTotal), style: const TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class OrderTotalsCard extends StatelessWidget {
  const OrderTotalsCard({super.key, required this.order});
  final Order order;

  Widget _row(String l, String v, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          Text(l, style: TextStyle(fontWeight: bold ? FontWeight.bold : null)),
          const Spacer(),
          Text(v, style: TextStyle(fontWeight: bold ? FontWeight.bold : null, fontSize: bold ? 16 : null)),
        ]),
      );

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            _row('Items', money(order.itemsPrice)),
            _row('Shipping', order.shippingPrice == 0 ? 'Free' : money(order.shippingPrice)),
            if (order.taxPrice > 0) _row('Tax', money(order.taxPrice)),
            const Divider(),
            _row('Total', money(order.totalPrice), bold: true),
            const SizedBox(height: 6),
            _row('Payment', '${order.paymentMethod == 'cod' ? 'Cash on delivery' : capitalize(order.paymentMethod)} · ${order.isPaid ? 'Paid' : 'Unpaid'}'),
          ]),
        ),
      );
}

class AddressCard extends StatelessWidget {
  const AddressCard({super.key, required this.address, this.title = 'Shipping address'});
  final Address address;
  final String title;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          leading: const Icon(Icons.location_on_outlined),
          title: Text('$title\n${address.fullName}', style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text('${address.oneLine}\n${address.phone}'),
          isThreeLine: true,
        ),
      );
}

class OrderTimeline extends StatelessWidget {
  const OrderTimeline({super.key, required this.order});
  final Order order;

  static const _steps = ['pending', 'processing', 'shipped', 'delivered'];
  static const _labels = {
    'pending': 'Order placed',
    'processing': 'Processing',
    'shipped': 'Shipped',
    'delivered': 'Delivered',
  };

  @override
  Widget build(BuildContext context) {
    if (order.status == 'cancelled') {
      return Row(children: [
        Icon(Icons.cancel, color: Colors.red.shade700),
        const SizedBox(width: 10),
        Text('Cancelled on ${dateTime(order.timeOf('cancelled'))}', style: TextStyle(color: Colors.red.shade700, fontWeight: FontWeight.w600)),
      ]);
    }
    final current = _steps.indexOf(order.status);
    final primary = Theme.of(context).colorScheme.primary;
    return Column(
      children: [
        for (var i = 0; i < _steps.length; i++)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(children: [
                Icon(i <= current ? Icons.check_circle : Icons.radio_button_unchecked, color: i <= current ? primary : Colors.grey),
                if (i < _steps.length - 1) Container(width: 2, height: 30, color: i < current ? primary : Colors.grey.shade300),
              ]),
              const SizedBox(width: 12),
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_labels[_steps[i]]!, style: TextStyle(fontWeight: i <= current ? FontWeight.bold : FontWeight.normal)),
                    if (order.timeOf(_steps[i]) != null)
                      Text(dateTime(order.timeOf(_steps[i])), style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }
}
