import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/core.dart';
import '../data/addresses_cubit.dart';

class AddressFormScreen extends StatefulWidget {
  const AddressFormScreen({super.key, this.existing});
  final Address? existing;

  @override
  State<AddressFormScreen> createState() => _AddressFormScreenState();
}

class _AddressFormScreenState extends State<AddressFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _fullName = TextEditingController(text: widget.existing?.fullName);
  late final _phone = TextEditingController(text: widget.existing?.phone);
  late final _line1 = TextEditingController(text: widget.existing?.line1);
  late final _line2 = TextEditingController(text: widget.existing?.line2);
  late final _city = TextEditingController(text: widget.existing?.city);
  late final _state = TextEditingController(text: widget.existing?.state);
  late final _postal = TextEditingController(text: widget.existing?.postalCode);
  late final _country = TextEditingController(text: widget.existing?.country);
  late bool _isDefault = widget.existing?.isDefault ?? false;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_fullName, _phone, _line1, _line2, _city, _state, _postal, _country]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final address = Address(
      id: widget.existing?.id,
      fullName: _fullName.text.trim(),
      phone: _phone.text.trim(),
      line1: _line1.text.trim(),
      line2: _line2.text.trim(),
      city: _city.text.trim(),
      state: _state.text.trim(),
      postalCode: _postal.text.trim(),
      country: _country.text.trim(),
      isDefault: _isDefault,
    );
    final cubit = context.read<AddressesCubit>();
    final err = widget.existing == null ? await cubit.add(address) : await cubit.update(address);
    if (!mounted) return;
    setState(() => _saving = false);
    if (err != null) {
      showSnack(context, err, error: true);
    } else {
      Navigator.pop(context, true);
    }
  }

  Widget _field(TextEditingController c, String label, {bool required = true, TextInputType? type}) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextFormField(
          controller: c,
          keyboardType: type,
          enabled: !_saving,
          decoration: InputDecoration(labelText: required ? label : '$label (optional)', border: const OutlineInputBorder()),
          validator: required ? (v) => (v == null || v.trim().isEmpty) ? '$label is required' : null : null,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? 'Add address' : 'Edit address')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _field(_fullName, 'Full name'),
                _field(_phone, 'Phone', type: TextInputType.phone),
                _field(_line1, 'Address line 1'),
                _field(_line2, 'Address line 2', required: false),
                _field(_city, 'City'),
                _field(_state, 'State / Province', required: false),
                _field(_postal, 'Postal code'),
                _field(_country, 'Country'),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Set as default address'),
                  value: _isDefault,
                  onChanged: _saving ? null : (v) => setState(() => _isDefault = v),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  child: _saving
                      ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                      : const Text('Save address'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
