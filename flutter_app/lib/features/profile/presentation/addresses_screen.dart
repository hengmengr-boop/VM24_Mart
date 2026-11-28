import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/core.dart';
import '../data/addresses_cubit.dart';
import 'address_form_screen.dart';

class AddressesScreen extends StatelessWidget {
  const AddressesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My addresses')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AddressFormScreen())),
        icon: const Icon(Icons.add),
        label: const Text('Add address'),
      ),
      body: BlocBuilder<AddressesCubit, AsyncState<List<Address>>>(
        builder: (context, state) => AsyncView<List<Address>>(
          state: state,
          onRetry: () => context.read<AddressesCubit>().load(),
          builder: (list) {
            if (list.isEmpty) {
              return const EmptyView(icon: Icons.location_off_outlined, title: 'No saved addresses', subtitle: 'Add one to check out faster.');
            }
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final a = list[i];
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.location_on_outlined),
                        title: Row(children: [
                          Flexible(child: Text(a.fullName, style: const TextStyle(fontWeight: FontWeight.w600))),
                          if (a.isDefault) ...[const SizedBox(width: 8), const Chip(label: Text('Default'), visualDensity: VisualDensity.compact)],
                        ]),
                        subtitle: Text('${a.oneLine}\n${a.phone}'),
                        isThreeLine: true,
                        trailing: PopupMenuButton<String>(
                          onSelected: (v) async {
                            if (v == 'edit') {
                              Navigator.of(context).push(MaterialPageRoute(builder: (_) => AddressFormScreen(existing: a)));
                            } else {
                              final ok = await confirmDialog(context, title: 'Delete address?', message: a.oneLine, confirm: 'Delete');
                              if (!ok || !context.mounted) return;
                              final err = await context.read<AddressesCubit>().remove(a.id!);
                              if (err != null && context.mounted) showSnack(context, err, error: true);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('Edit')),
                            PopupMenuItem(value: 'delete', child: Text('Delete')),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
