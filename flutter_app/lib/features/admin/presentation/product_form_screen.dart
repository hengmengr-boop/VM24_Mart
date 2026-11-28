import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/core.dart';
import '../data/admin_service.dart';

class _VariantRow {
  _VariantRow({
    this.id,
    String size = '',
    String color = '',
    String sku = '',
    String price = '',
    String stock = '0',
  }) : size = TextEditingController(text: size),
       color = TextEditingController(text: color),
       sku = TextEditingController(text: sku),
       price = TextEditingController(text: price),
       stock = TextEditingController(text: stock);

  final String? id;
  final TextEditingController size, color, sku, price, stock;

  void dispose() {
    size.dispose();
    color.dispose();
    sku.dispose();
    price.dispose();
    stock.dispose();
  }
}

class _Picked {
  const _Picked(this.file, this.bytes);
  final XFile file;
  final Uint8List bytes;
}

/// Create / edit a product, manage variants and upload images.
class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, this.product});
  final Product? product;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final Product? _p = widget.product;

  late final _name = TextEditingController(text: _p?.name);
  late final _description = TextEditingController(text: _p?.description);
  late final _brand = TextEditingController(text: _p?.brand);
  late final _sku = TextEditingController(text: _p?.sku);
  late final _price = TextEditingController(
    text: _p == null ? '' : _p.price.toString(),
  );
  late final _discount = TextEditingController(
    text: _p?.discountPrice?.toString() ?? '',
  );
  late final _stock = TextEditingController(text: '${_p?.stock ?? 0}');
  late final _threshold = TextEditingController(
    text: '${_p?.lowStockThreshold ?? 5}',
  );
  late final _tags = TextEditingController(text: _p?.tags.join(', ') ?? '');

  List<Category> _cats = [];
  bool _loadingCats = true;
  String? _categoryId;
  String? _subId;
  late bool _featured = _p?.isFeatured ?? false;
  late bool _active = _p?.isActive ?? true;

  final List<_VariantRow> _variants = [];
  late List<ProductImage> _images = _p?.images ?? [];
  final List<_Picked> _picked = [];
  bool _saving = false;

  bool get _isEdit => _p != null;

  @override
  void initState() {
    super.initState();
    _categoryId = _p?.category?.id;
    _subId = _p?.subCategory?.id;
    for (final v in _p?.variants ?? const <Variant>[]) {
      _variants.add(
        _VariantRow(
          id: v.id,
          size: v.size ?? '',
          color: v.color ?? '',
          sku: v.sku ?? '',
          price: v.price?.toString() ?? '',
          stock: '${v.stock}',
        ),
      );
    }
    _loadCategories();
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _description,
      _brand,
      _sku,
      _price,
      _discount,
      _stock,
      _threshold,
      _tags,
    ]) {
      c.dispose();
    }
    for (final v in _variants) {
      v.dispose();
    }
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final list = await context.read<AdminService>().categories();
      if (!mounted) return;
      setState(() {
        _cats = list;
        _loadingCats = false;
        if (!list.any((c) => c.id == _categoryId && c.isRoot))
          _categoryId = null;
        if (!list.any((c) => c.id == _subId && c.parentId == _categoryId))
          _subId = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _loadingCats = false);
      showSnack(
        context,
        'Could not load categories: ${e.message}',
        error: true,
      );
    }
  }

  Future<void> _pickImages() async {
    final files = await ImagePicker().pickMultiImage();
    if (files.isEmpty) return;
    final added = <_Picked>[];
    for (final f in files) {
      added.add(_Picked(f, await f.readAsBytes()));
    }
    if (!mounted) return;
    setState(() => _picked.addAll(added));
  }

  Future<void> _deleteImage(ProductImage img) async {
    final ok = await confirmDialog(
      context,
      title: 'Delete image?',
      message: 'This image will be removed from the product.',
      confirm: 'Delete',
    );
    if (!ok || !mounted) return;
    try {
      final updated = await context.read<AdminService>().deleteImage(
        _p!.id,
        img.id,
      );
      if (mounted) setState(() => _images = updated.images);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_categoryId == null) {
      showSnack(context, 'Please choose a category', error: true);
      return;
    }

    final variants = <Map<String, dynamic>>[];
    for (final v in _variants) {
      final size = v.size.text.trim();
      final color = v.color.text.trim();
      if (size.isEmpty && color.isEmpty) continue;
      variants.add({
        if (v.id != null) '_id': v.id,
        'size': size,
        'color': color,
        'sku': v.sku.text.trim(),
        if (v.price.text.trim().isNotEmpty)
          'price': double.parse(v.price.text.trim()),
        'stock': int.tryParse(v.stock.text.trim()) ?? 0,
      });
    }

    final body = <String, dynamic>{
      'name': _name.text.trim(),
      'description': _description.text.trim(),
      'brand': _brand.text.trim(),
      'price': double.parse(_price.text.trim()),
      'discountPrice': _discount.text.trim().isEmpty
          ? null
          : double.parse(_discount.text.trim()),
      'category': _categoryId,
      'subCategory': _subId,
      'sku': _sku.text.trim(),
      'stock': int.tryParse(_stock.text.trim()) ?? 0,
      'lowStockThreshold': int.tryParse(_threshold.text.trim()) ?? 5,
      'tags': _tags.text.trim(),
      'isFeatured': _featured,
      'isActive': _active,
      'variants': variants,
    };

    setState(() => _saving = true);
    final admin = context.read<AdminService>();
    try {
      final saved = _isEdit
          ? await admin.updateProduct(_p!.id, body)
          : await admin.createProduct(body);
      if (_picked.isNotEmpty) {
        try {
          await admin.uploadImages(
            saved.id,
            _picked.map((e) => e.file).toList(),
          );
        } on ApiException catch (e) {
          if (mounted)
            showSnack(
              context,
              'Product saved, but image upload failed: ${e.message}',
              error: true,
            );
        }
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showSnack(context, e.message, error: true);
      }
    }
  }

  // ---------- helpers ----------
  Widget _field(
    TextEditingController c,
    String label, {
    String? Function(String?)? validator,
    TextInputType? type,
    int maxLines = 1,
    String? helper,
  }) {
    return TextFormField(
      controller: c,
      enabled: !_saving,
      keyboardType: type,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        helperText: helper,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
      validator: validator,
    );
  }

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Required' : null;
  String? _money(String? v) =>
      (double.tryParse((v ?? '').trim()) == null || double.parse(v!.trim()) < 0)
      ? 'Enter a valid amount'
      : null;
  String? _optionalMoney(String? v) =>
      (v == null || v.trim().isEmpty) ? null : _money(v);
  String? _int(String? v) =>
      (int.tryParse((v ?? '').trim()) == null || int.parse(v!.trim()) < 0)
      ? 'Whole number ≥ 0'
      : null;

  Widget _section(String title, List<Widget> children) => Card(
    margin: const EdgeInsets.only(bottom: 16),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    ),
  );

  Widget _pair(Widget a, Widget b) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: a),
      const SizedBox(width: 12),
      Expanded(child: b),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final roots = _cats.where((c) => c.isRoot).toList();
    final subs = _cats
        .where((c) => c.parentId == _categoryId && _categoryId != null)
        .toList();
    final hasVariants = _variants.any(
      (v) => v.size.text.trim().isNotEmpty || v.color.text.trim().isNotEmpty,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit product' : 'New product'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save'),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _section('Basic information', [
                  _field(_name, 'Product name', validator: _required),
                  const SizedBox(height: 14),
                  _field(
                    _description,
                    'Description',
                    validator: _required,
                    maxLines: 4,
                  ),
                  const SizedBox(height: 14),
                  _pair(
                    _field(_brand, 'Brand'),
                    _field(_sku, 'SKU', helper: 'Must be unique'),
                  ),
                  const SizedBox(height: 14),
                  _field(
                    _tags,
                    'Tags',
                    helper: 'Comma separated, e.g. summer, cotton',
                  ),
                ]),
                _section('Pricing & stock', [
                  _pair(
                    _field(
                      _price,
                      'Price (\$)',
                      validator: _money,
                      type: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                    _field(
                      _discount,
                      'Discount price (\$)',
                      validator: _optionalMoney,
                      type: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      helper: 'Optional',
                    ),
                  ),
                  const SizedBox(height: 14),
                  _pair(
                    _field(
                      _stock,
                      'Stock quantity',
                      validator: _int,
                      type: TextInputType.number,
                      helper: hasVariants
                          ? 'Ignored: variants control stock'
                          : null,
                    ),
                    _field(
                      _threshold,
                      'Low-stock alert at',
                      validator: _int,
                      type: TextInputType.number,
                    ),
                  ),
                ]),
                _section('Category', [
                  if (_loadingCats)
                    const LinearProgressIndicator()
                  else if (roots.isEmpty)
                    const Text(
                      'No categories yet. Create one in the Categories tab first.',
                    )
                  else ...[
                    DropdownButtonFormField<String>(
                      value: _categoryId,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: [
                        for (final c in roots)
                          DropdownMenuItem(value: c.id, child: Text(c.name)),
                      ],
                      onChanged: _saving
                          ? null
                          : (v) => setState(() {
                              _categoryId = v;
                              _subId = null;
                            }),
                      validator: (v) => v == null ? 'Select a category' : null,
                    ),
                    if (subs.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String?>(
                        value: _subId,
                        decoration: const InputDecoration(
                          labelText: 'Sub-category (optional)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('None'),
                          ),
                          for (final c in subs)
                            DropdownMenuItem<String?>(
                              value: c.id,
                              child: Text(c.name),
                            ),
                        ],
                        onChanged: _saving
                            ? null
                            : (v) => setState(() => _subId = v),
                      ),
                    ],
                  ],
                ]),
                _section('Variants (sizes / colors)', [
                  const Text(
                    'Leave empty for a simple product. When variants exist, each one has its own stock.',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < _variants.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SizedBox(
                            width: 110,
                            child: _field(_variants[i].size, 'Size'),
                          ),
                          SizedBox(
                            width: 110,
                            child: _field(_variants[i].color, 'Color'),
                          ),
                          SizedBox(
                            width: 120,
                            child: _field(_variants[i].sku, 'SKU'),
                          ),
                          SizedBox(
                            width: 110,
                            child: _field(
                              _variants[i].price,
                              'Price',
                              validator: _optionalMoney,
                              type: const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 90,
                            child: _field(
                              _variants[i].stock,
                              'Stock',
                              validator: _int,
                              type: TextInputType.number,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Remove variant',
                            icon: Icon(
                              Icons.remove_circle_outline,
                              color: theme.colorScheme.error,
                            ),
                            onPressed: _saving
                                ? null
                                : () => setState(
                                    () => _variants.removeAt(i).dispose(),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: _saving
                        ? null
                        : () => setState(() => _variants.add(_VariantRow())),
                    icon: const Icon(Icons.add),
                    label: const Text('Add variant'),
                  ),
                ]),
                _section('Images', [
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final img in _images)
                        Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: AppImage(
                                url: img.url,
                                width: 100,
                                height: 100,
                              ),
                            ),
                            Positioned(
                              top: 2,
                              right: 2,
                              child: InkWell(
                                onTap: _saving ? null : () => _deleteImage(img),
                                child: const CircleAvatar(
                                  radius: 12,
                                  backgroundColor: Colors.black54,
                                  child: Icon(
                                    Icons.close,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      for (var i = 0; i < _picked.length; i++)
                        Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.memory(
                                _picked[i].bytes,
                                width: 100,
                                height: 100,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              top: 2,
                              right: 2,
                              child: InkWell(
                                onTap: _saving
                                    ? null
                                    : () => setState(() => _picked.removeAt(i)),
                                child: const CircleAvatar(
                                  radius: 12,
                                  backgroundColor: Colors.black54,
                                  child: Icon(
                                    Icons.close,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                            const Positioned(
                              bottom: 4,
                              left: 4,
                              child: Chip(
                                label: Text(
                                  'New',
                                  style: TextStyle(fontSize: 10),
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                            ),
                          ],
                        ),
                      InkWell(
                        onTap: _saving ? null : _pickImages,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: theme.colorScheme.outline,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_photo_alternate_outlined),
                              SizedBox(height: 4),
                              Text('Add'),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'JPG, PNG or WEBP · max 5 MB each. New images upload when you press Save.',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ]),
                _section('Visibility', [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Active (visible in the store)'),
                    value: _active,
                    onChanged: _saving
                        ? null
                        : (v) => setState(() => _active = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Featured (shown on the home banner)'),
                    value: _featured,
                    onChanged: _saving
                        ? null
                        : (v) => setState(() => _featured = v),
                  ),
                ]),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
