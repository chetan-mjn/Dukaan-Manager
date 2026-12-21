import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../ledger/repositories/mock_parties_store.dart';
import '../../shared/utils/money.dart';
import '../../shared/widgets/amount_input.dart';
import '../../shared/widgets/form_action_bar.dart';
import '../models/supplier.dart';
import '../repositories/supplier_repository.dart';

/// Add or Edit supplier form with shopkeeper-friendly validation.
class SupplierFormScreen extends StatefulWidget {
  const SupplierFormScreen({
    super.key,
    this.supplier,
    this.repository,
  });

  final Supplier? supplier;
  final SupplierRepository? repository;

  bool get isEditing => supplier != null;

  @override
  State<SupplierFormScreen> createState() => _SupplierFormScreenState();
}

class _SupplierFormScreenState extends State<SupplierFormScreen> {
  static final RegExp _mobileRegex = RegExp(r'^\d{10}$');
  static final RegExp _gstinRegex =
      RegExp(r'^\d{2}[A-Z]{5}\d{4}[A-Z]{1}[1-9A-Z]{1}Z[0-9A-Z]{1}$');

  final _formKey = GlobalKey<FormState>();
  late final SupplierRepository _repository;

  late final TextEditingController _nameController;
  late final TextEditingController _contactPersonController;
  late final TextEditingController _mobileController;
  late final TextEditingController _addressController;
  late final TextEditingController _gstinController;
  late final TextEditingController _openingBalanceController;
  late final TextEditingController _remarksController;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? createSupplierRepository();
    final existing = widget.supplier;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _contactPersonController =
        TextEditingController(text: existing?.contactPerson ?? '');
    _mobileController = TextEditingController(text: existing?.mobile ?? '');
    _addressController = TextEditingController(text: existing?.address ?? '');
    _gstinController = TextEditingController(text: existing?.gstin ?? '');
    _openingBalanceController = TextEditingController(
      text: existing != null && existing.openingBalancePaise != 0
          ? Money.paiseToInputString(existing.openingBalancePaise)
          : '',
    );
    _remarksController = TextEditingController(text: existing?.remarks ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _contactPersonController.dispose();
    _mobileController.dispose();
    _addressController.dispose();
    _gstinController.dispose();
    _openingBalanceController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final openingBalancePaise = _openingBalanceController.text.trim().isEmpty
        ? 0
        : Money.tryParseRupeesToPaise(_openingBalanceController.text) ?? 0;

    final contactText = _contactPersonController.text.trim();
    final addressText = _addressController.text.trim();
    final gstinText = _gstinController.text.trim().toUpperCase();
    final remarksText = _remarksController.text.trim();

    setState(() => _saving = true);

    try {
      final existing = widget.supplier;
      final payload = (existing ??
              Supplier(
                id: '',
                shopId: MockPartiesStore.sampleShopId,
                name: '',
                mobile: '',
              ))
          .copyWith(
        name: _nameController.text.trim(),
        contactPerson: contactText.isEmpty ? null : contactText,
        mobile: _mobileController.text.trim(),
        address: addressText.isEmpty ? null : addressText,
        gstin: gstinText.isEmpty ? null : gstinText,
        openingBalancePaise:
            existing != null ? existing.openingBalancePaise : openingBalancePaise,
        remarks: remarksText.isEmpty ? null : remarksText,
      );

      final saved = widget.isEditing
          ? await _repository.updateSupplier(payload)
          : await _repository.createSupplier(payload);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEditing ? 'Supplier updated' : 'Supplier saved',
          ),
        ),
      );
      Navigator.of(context).pop(saved);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save supplier: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: true,
        title: Text(widget.isEditing ? 'Edit Supplier' : 'Add Supplier'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Supplier Name *',
                    prefixIcon: Icon(Icons.storefront_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter supplier name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _contactPersonController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Contact Person (Optional)',
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _mobileController,
                  keyboardType: TextInputType.phone,
                  maxLength: 10,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Mobile Number *',
                    hintText: '10-digit mobile number',
                    prefixIcon: Icon(Icons.phone_outlined),
                    counterText: '',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final text = (value ?? '').trim();
                    if (!_mobileRegex.hasMatch(text)) {
                      return 'Enter a valid 10-digit mobile number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _addressController,
                  maxLines: 2,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Address (Optional)',
                    prefixIcon: Icon(Icons.location_on_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _gstinController,
                  textCapitalization: TextCapitalization.characters,
                  maxLength: 15,
                  decoration: const InputDecoration(
                    labelText: 'GSTIN (Optional)',
                    hintText: '15-character GSTIN',
                    prefixIcon: Icon(Icons.badge_outlined),
                    counterText: '',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final text = (value ?? '').trim().toUpperCase();
                    if (text.isEmpty) return null;
                    if (!_gstinRegex.hasMatch(text)) {
                      return 'Enter a valid 15-character GSTIN';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                AmountInput(
                  controller: _openingBalanceController,
                  labelText: 'Opening Balance (Optional)',
                  hintText: '0.00',
                  // TEMPORARY: confirm with Intern 3 whether opening balance can
                  // be edited after supplier creation.
                  enabled: !widget.isEditing,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _remarksController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Remarks (Optional)',
                    prefixIcon: Icon(Icons.notes_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 24),
                FormActionBar(
                  saveLabel: 'Save',
                  isSaving: _saving,
                  onCancel: () => Navigator.of(context).pop(),
                  onSave: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
