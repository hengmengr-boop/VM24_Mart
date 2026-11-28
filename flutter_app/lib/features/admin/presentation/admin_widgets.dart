import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/core.dart';

/// Wraps a DataTable so it scrolls horizontally on small screens and fills the width on big ones.
class DataCard extends StatelessWidget {
  const DataCard({super.key, required this.table});
  final Widget table;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(constraints: BoxConstraints(minWidth: box.maxWidth), child: table),
        ),
      ),
    );
  }
}

/// Loading / error / empty handling + pagination bar for any PagedCubit<T>.
class PagedTable<T> extends StatelessWidget {
  const PagedTable({super.key, required this.builder, this.emptyTitle = 'Nothing here yet', this.emptyIcon = Icons.inbox_outlined});
  final Widget Function(List<T> items) builder;
  final String emptyTitle;
  final IconData emptyIcon;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PagedCubit<T>, PagedState<T>>(
      builder: (context, s) {
        if (s.items.isEmpty && s.isLoading) return const LoadingView();
        if (s.items.isEmpty && s.error != null) {
          return ErrorView(message: s.error!, onRetry: () => context.read<PagedCubit<T>>().refresh());
        }
        if (s.items.isEmpty) return EmptyView(icon: emptyIcon, title: emptyTitle);
        return Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  SingleChildScrollView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 8), child: DataCard(table: builder(s.items))),
                  if (s.isLoading) const Positioned(top: 0, left: 0, right: 0, child: LinearProgressIndicator()),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  Text('${s.total} total', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                  const Spacer(),
                  Text('Page ${s.page} of ${s.pages}'),
                  IconButton(
                    tooltip: 'Previous page',
                    onPressed: s.page > 1 && !s.isLoading ? () => context.read<PagedCubit<T>>().loadPage(s.page - 1) : null,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  IconButton(
                    tooltip: 'Next page',
                    onPressed: s.hasMore && !s.isLoading ? () => context.read<PagedCubit<T>>().loadPage(s.page + 1) : null,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Search box with debounce for admin toolbars.
class SearchField extends StatefulWidget {
  const SearchField({super.key, required this.hint, required this.onChanged});
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  final _controller = TextEditingController();
  final _debounce = Debouncer();

  @override
  void dispose() {
    _controller.dispose();
    _debounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      onChanged: (v) => _debounce.run(() => widget.onChanged(v.trim())),
      decoration: InputDecoration(
        hintText: widget.hint,
        prefixIcon: const Icon(Icons.search),
        isDense: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
