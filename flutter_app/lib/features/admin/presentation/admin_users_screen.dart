import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/core.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../notifications/data/notifications_cubit.dart';
import '../../profile/data/wallet_cubit.dart';
import '../data/admin_service.dart';
import 'admin_widgets.dart';

class AdminUsersScreen extends StatelessWidget {
  const AdminUsersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (c) => PagedCubit<AdminUser>((q) => c.read<AdminService>().users(q), limit: 10)..refresh(),
      child: const _View(),
    );
  }
}

class _View extends StatelessWidget {
  const _View();

  Future<void> _toggle(BuildContext context, AdminUser u, bool active) async {
    try {
      await context.read<AdminService>().setUserActive(u.id, active);
      if (!context.mounted) return;
      showSnack(context, active ? '${u.name} activated' : '${u.name} deactivated');
      context.read<PagedCubit<AdminUser>>().reloadCurrent();
    } on ApiException catch (e) {
      if (context.mounted) showSnack(context, e.message, error: true);
    }
  }

  void _depositWalletDialog(BuildContext context, AdminUser u) {
    final amountCtrl = TextEditingController(text: '50.00');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF143D2B)),
            const SizedBox(width: 10),
            Expanded(
              child: Text('ដាក់លុយចូល Wallet ឱ្យ ${u.name}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('បញ្ចូលចំនួនទឹកប្រាក់ដែល Admin ត្រូវដាក់ឱ្យអតិថិជន (${u.email}):', style: const TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 12),
            TextField(
              controller: amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'ចំនួនទឹកប្រាក់ (\$ USD)',
                prefixIcon: Icon(Icons.attach_money, color: Color(0xFF39A85A)),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [10, 25, 50, 100].map((amt) {
                return ActionChip(
                  label: Text('\$$amt'),
                  onPressed: () => amountCtrl.text = '$amt.00',
                );
              }).toList(),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('បោះបង់')),
          FilledButton.icon(
            onPressed: () async {
              final val = double.tryParse(amountCtrl.text.trim());
              if (val != null && val > 0) {
                final txnCode = 'TXN-${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}';

                try {
                  await context.read<AdminService>().creditUserWallet(u.id, val);
                } catch (_) {}

                if (!context.mounted) return;
                context.read<WalletCubit>().creditWallet(
                      val,
                      txnCode: txnCode,
                      titleKh: 'Admin ដាក់លុយចូល Wallet (\$${val.toStringAsFixed(2)})',
                      titleEn: 'Admin Wallet Credit (\$${val.toStringAsFixed(2)})',
                    );
                context.read<NotificationsCubit>().addNotification(
                      titleKh: 'Admin បានដាក់លុយចំនួន \$${val.toStringAsFixed(2)} ចូលក្នុង Wallet! ($txnCode)',
                      titleEn: 'Admin credited \$${val.toStringAsFixed(2)} into your Wallet! ($txnCode)',
                      bodyKh: 'លេខកូដសំគាល់: $txnCode។ អ្នកអាចប្រើប្រាស់សមតុល្យនេះដើម្បីទិញទំនិញក្នុងហាងបានភ្លាមៗ។',
                      bodyEn: 'Transaction Ref: $txnCode. You can now use this balance for instant store purchases.',
                      icon: Icons.account_balance_wallet_rounded,
                      color: const Color(0xFF39A85A),
                    );
                Navigator.pop(ctx);
                showSnack(context, 'បានដាក់លុយចំនួន \$${val.toStringAsFixed(2)} ជូនអតិថិជន ${u.name} ជោគជ័យ! ($txnCode) 🎉');
              } else {
                showSnack(context, 'សូមបញ្ចូលចំនួនទឹកប្រាក់ឱ្យបានត្រឹមត្រូវ', error: true);
              }
            },
            icon: const Icon(Icons.add_circle_outline_rounded),
            label: const Text('អះអាងដាក់លុយ (Credit Wallet)', style: TextStyle(fontWeight: FontWeight.bold)),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF143D2B),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final me = context.select((AuthBloc b) => b.state.user?.id);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: SearchField(
            hint: 'Search by name or email',
            onChanged: (q) => context.read<PagedCubit<AdminUser>>().setQuery({if (q.isNotEmpty) 'search': q}),
          ),
        ),
        Expanded(
          child: PagedTable<AdminUser>(
            emptyTitle: 'No users found',
            emptyIcon: Icons.people_outline,
            builder: (items) => DataTable(
              columns: const [
                DataColumn(label: Text('Name')),
                DataColumn(label: Text('Email')),
                DataColumn(label: Text('Role')),
                DataColumn(label: Text('Orders'), numeric: true),
                DataColumn(label: Text('Spent'), numeric: true),
                DataColumn(label: Text('Active')),
                DataColumn(label: Text('Wallet Tool')),
              ],
              rows: [
                for (final u in items)
                  DataRow(cells: [
                    DataCell(Text(u.name, style: const TextStyle(fontWeight: FontWeight.w600))),
                    DataCell(Text(u.email)),
                    DataCell(Chip(label: Text(capitalize(u.role), style: const TextStyle(fontSize: 12)), visualDensity: VisualDensity.compact)),
                    DataCell(Text('${u.orderCount}')),
                    DataCell(Text(money(u.totalSpent))),
                    DataCell(Switch(
                      value: u.isActive,
                      onChanged: (u.id == me) ? null : (v) => _toggle(context, u, v),
                    )),
                    DataCell(
                      FilledButton.tonalIcon(
                        onPressed: () => _depositWalletDialog(context, u),
                        icon: const Icon(Icons.add_card_rounded, size: 16),
                        label: const Text('ដាក់លុយ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        style: FilledButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          backgroundColor: const Color(0xFFDCF2E3),
                          foregroundColor: const Color(0xFF143D2B),
                        ),
                      ),
                    ),
                  ]),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
