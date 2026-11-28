import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/core.dart';
import '../data/admin_service.dart';
import 'admin_order_detail_screen.dart';
import 'admin_widgets.dart';

class AdminOrdersScreen extends StatelessWidget {
  const AdminOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (c) => PagedCubit<Order>((q) => c.read<AdminService>().orders(q), limit: 10)..refresh(),
      child: const _View(),
    );
  }
}

class _View extends StatefulWidget {
  const _View();

  @override
  State<_View> createState() => _ViewState();
}

class _ViewState extends State<_View> {
  String? _status;
  String _search = '';

  void _apply() => context.read<PagedCubit<Order>>().setQuery({
        if (_status != null) 'status': _status,
        if (_search.isNotEmpty) 'search': _search,
      });

  Future<void> _open(Order o) async {
    final changed = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => AdminOrderDetailScreen(order: o)));
    if (changed == true && mounted) context.read<PagedCubit<Order>>().reloadCurrent();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: SearchField(hint: 'Search by order number', onChanged: (q) { _search = q; _apply(); }),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(label: const Text('All'), selected: _status == null, onSelected: (_) { setState(() => _status = null); _apply(); }),
              ),
              for (final s in orderStatuses)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(label: Text(capitalize(s)), selected: _status == s, onSelected: (_) { setState(() => _status = s); _apply(); }),
                ),
            ],
          ),
        ),
        Expanded(
          child: PagedTable<Order>(
            emptyTitle: 'No orders found',
            emptyIcon: Icons.receipt_long_outlined,
            builder: (items) => DataTable(
              showCheckboxColumn: false,
              columns: const [
                DataColumn(label: Text('Order')),
                DataColumn(label: Text('Customer')),
                DataColumn(label: Text('Date')),
                DataColumn(label: Text('Items'), numeric: true),
                DataColumn(label: Text('Total'), numeric: true),
                DataColumn(label: Text('Payment')),
                DataColumn(label: Text('Status')),
                DataColumn(label: Text('')),
              ],
              rows: [
                for (final o in items)
                  DataRow(onSelectChanged: (_) => _open(o), cells: [
                    DataCell(Text(o.orderNumber, style: const TextStyle(fontWeight: FontWeight.w600))),
                    DataCell(Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(o.customerName ?? '-'),
                        Text(o.customerEmail ?? '', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                      ],
                    )),
                    DataCell(Text(shortDate(o.createdAt))),
                    DataCell(Text('${o.itemCount}')),
                    DataCell(Text(money(o.totalPrice), style: const TextStyle(fontWeight: FontWeight.bold))),
                    DataCell(Text('${o.paymentMethod.toUpperCase()} · ${o.isPaid ? 'Paid' : 'Unpaid'}')),
                    DataCell(StatusChip(o.status)),
                    DataCell(TextButton(onPressed: () => _open(o), child: const Text('View'))),
                  ]),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
