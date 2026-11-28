import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/core.dart';
import '../data/admin_cubits.dart';
import '../data/admin_service.dart';

class AdminCategoriesScreen extends StatelessWidget {
  const AdminCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (c) => AdminCategoriesCubit(c.read<AdminService>())..load(),
      child: const _View(),
    );
  }
}

class _View extends StatelessWidget {
  const _View();

  Future<void> _openDialog(BuildContext context, List<Category> all, {Category? existing, String? parentId}) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _CategoryDialog(all: all, existing: existing, presetParent: parentId),
    );
    if (saved == true && context.mounted) context.read<AdminCategoriesCubit>().load(silent: true);
  }

  Future<void> _delete(BuildContext context, Category c) async {
    final ok = await confirmDialog(context, title: 'Delete category?', message: '"${c.name}" will be deleted.', confirm: 'Delete');
    if (!ok || !context.mounted) return;
    try {
      await context.read<AdminService>().deleteCategory(c.id);
      if (!context.mounted) return;
      showSnack(context, 'Category deleted');
      context.read<AdminCategoriesCubit>().load(silent: true);
    } on ApiException catch (e) {
      if (context.mounted) showSnack(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AdminCategoriesCubit, AsyncState<List<Category>>>(
      builder: (context, state) => AsyncView<List<Category>>(
        state: state,
        onRetry: () => context.read<AdminCategoriesCubit>().load(),
        builder: (all) {
          final roots = all.where((c) => c.isRoot).toList();
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Row(children: [
                  Text('${all.length} categories', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: () => _openDialog(context, all),
                    icon: const Icon(Icons.add),
                    label: const Text('Add category'),
                  ),
                ]),
              ),
              Expanded(
                child: roots.isEmpty
                    ? const EmptyView(icon: Icons.category_outlined, title: 'No categories yet', subtitle: 'Create your first category to organise products.')
                    : RefreshIndicator(
                        onRefresh: () => context.read<AdminCategoriesCubit>().load(silent: true),
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          children: [
                            for (final root in roots)
                              Card(
                                child: Column(children: [
                                  _tile(context, all, root, isRoot: true),
                                  for (final child in all.where((c) => c.parentId == root.id)) ...[
                                    const Divider(height: 1),
                                    _tile(context, all, child, isRoot: false),
                                  ],
                                ]),
                              ),
                          ],
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _tile(BuildContext context, List<Category> all, Category c, {required bool isRoot}) {
    return ListTile(
      contentPadding: EdgeInsets.only(left: isRoot ? 16 : 48, right: 8),
      leading: c.imageUrl != null && c.imageUrl!.isNotEmpty
          ? ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 40,
                height: 40,
                child: AppImage(url: c.imageUrl!, fit: BoxFit.cover),
              ),
            )
          : Icon(isRoot ? Icons.folder_outlined : Icons.subdirectory_arrow_right),
      title: Text(c.isActive ? c.name : '${c.name} (hidden)', style: TextStyle(fontWeight: isRoot ? FontWeight.w600 : null)),
      subtitle: Text('${c.productCount} products'),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        if (isRoot)
          IconButton(
              tooltip: 'Add sub-category',
              icon: const Icon(Icons.add_circle_outline),
              onPressed: () => _openDialog(context, all, parentId: c.id)),
        IconButton(tooltip: 'Edit', icon: const Icon(Icons.edit_outlined), onPressed: () => _openDialog(context, all, existing: c)),
        IconButton(
            tooltip: 'Delete',
            icon: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error),
            onPressed: () => _delete(context, c)),
      ]),
    );
  }
}

class _CategoryDialog extends StatefulWidget {
  const _CategoryDialog({required this.all, this.existing, this.presetParent});
  final List<Category> all;
  final Category? existing;
  final String? presetParent;

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _sort;
  late final TextEditingController _imageUrlCtrl;
  String? _parent;
  bool _active = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.existing?.name);
    _description = TextEditingController(text: widget.existing?.description);
    _sort = TextEditingController(text: '${widget.existing?.sortOrder ?? 0}');
    _imageUrlCtrl = TextEditingController(text: widget.existing?.imageUrl);
    _parent = widget.existing?.parentId ?? widget.presetParent;
    _active = widget.existing?.isActive ?? true;
  }

  bool get _hasChildren => widget.existing != null && widget.all.any((c) => c.parentId == widget.existing!.id);

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _sort.dispose();
    _imageUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (file == null) return;
    setState(() { _saving = true; _error = null; });
    try {
      final url = await context.read<AdminService>().uploadCategoryImage(file);
      setState(() {
        _imageUrlCtrl.text = url;
        _saving = false;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e.message;
        });
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _saving = true; _error = null; });
    final body = {
      'name': _name.text.trim(),
      'description': _description.text.trim(),
      'image': (_imageUrlCtrl.text.trim().isNotEmpty) ? {'url': _imageUrlCtrl.text.trim()} : null,
      'sortOrder': int.tryParse(_sort.text.trim()) ?? 0,
      'isActive': _active,
      'parent': _parent,
    };
    try {
      final admin = context.read<AdminService>();
      if (widget.existing == null) {
        await admin.createCategory(body);
      } else {
        await admin.updateCategory(widget.existing!.id, body);
      }
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) setState(() { _saving = false; _error = e.message; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final roots = widget.all.where((c) => c.isRoot && c.id != widget.existing?.id).toList();
    return AlertDialog(
      title: Text(widget.existing == null ? 'New category' : 'Edit category'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ),
                // Category Image Picker Section
                Center(
                  child: Stack(
                    children: [
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.grey.shade200,
                          border: Border.all(color: const Color(0xFF39A85A), width: 2),
                        ),
                        child: ClipOval(
                          child: (_imageUrlCtrl.text.trim().isNotEmpty)
                              ? AppImage(url: _imageUrlCtrl.text.trim(), fit: BoxFit.cover)
                              : const Icon(Icons.category_outlined, size: 36, color: Colors.grey),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: CircleAvatar(
                          radius: 16,
                          backgroundColor: const Color(0xFF143D2B),
                          child: IconButton(
                            icon: const Icon(Icons.camera_alt, size: 14, color: Color(0xFFC7F36A)),
                            onPressed: _saving ? null : _pickImage,
                            tooltip: 'Upload category image',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _imageUrlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Category Image URL (optional)',
                    helperText: 'Upload above or paste any .jpg/.png/.webp link',
                    prefixIcon: Icon(Icons.link),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) => setState(() {}),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Name', border: OutlineInputBorder()),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _description,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Description (optional)', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  value: roots.any((c) => c.id == _parent) ? _parent : null,
                  decoration: InputDecoration(
                    labelText: 'Parent category',
                    helperText: _hasChildren ? 'Has sub-categories, so it must stay top-level' : null,
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    const DropdownMenuItem<String?>(value: null, child: Text('None (top-level)')),
                    for (final c in roots) DropdownMenuItem<String?>(value: c.id, child: Text(c.name)),
                  ],
                  onChanged: _hasChildren || _saving ? null : (v) => setState(() => _parent = v),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _sort,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Sort order', helperText: 'Lower numbers appear first', border: OutlineInputBorder()),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active'),
                  value: _active,
                  onChanged: _saving ? null : (v) => setState(() => _active = v),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _saving ? null : () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Save'),
        ),
      ],
    );
  }
}
