import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../ledger/repositories/mock_parties_store.dart';
import '../../shared/utils/money.dart';
import '../../shared/widgets/amount_input.dart';
import '../../shared/widgets/form_action_bar.dart';
import '../models/customer.dart';
import '../repositories/customer_repository.dart';

/// Add or Edit customer form with shopkeeper-friendly validation.
class CustomerFormScreen extends StatefulWidget {
  const CustomerFormScreen({
    super.key,
    this.customer,
    this.repository,
  });

  final Customer? customer;
  final CustomerRepository? repository;

  bool get isEditing => customer != null;

  @override
  State<CustomerFormScreen> createState() => _CustomerFormScreenState();
}

class _CustomerFormScreenState extends State<CustomerFormScreen> {
  static final RegExp _mobileRegex = RegExp(r'^\d{10}$');
  static final RegExp _gstinRegex =
      RegExp(r'^\d{2}[A-Z]{5}\d{4}[A-Z]{1}[1-9A-Z]{1}Z[0-9A-Z]{1}$');

  final _formKey = GlobalKey<FormState>();
  late final CustomerRepository _repository;

  late final TextEditingController _nameController;
  late final TextEditingController _mobileController;
  late final TextEditingController _addressController;
  late final TextEditingController _gstinController;
  late final TextEditingController _creditLimitController;
  late final TextEditingController _openingBalanceController;
  late final TextEditingController _remarksController;

  late CustomerType _customerType;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? createCustomerRepository();
    final existing = widget.customer;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _mobileController = TextEditingController(text: existing?.mobile ?? '');
    _addressController = TextEditingController(text: existing?.address ?? '');
    _gstinController = TextEditingController(text: existing?.gstin ?? '');
    _creditLimitController = TextEditingController(
      text: existing != null && existing.creditLimitPaise > 0
          ? Money.paiseToInputString(existing.creditLimitPaise)
          : '',
    );
    _openingBalanceController = TextEditingController(
      text: existing != null && existing.openingBalancePaise != 0
          ? Money.paiseToInputString(existing.openingBalancePaise)
          : '',
    );
    _remarksController = TextEditingController(text: existing?.remarks ?? '');
    _customerType = existing?.customerType ?? CustomerType.retail;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    _addressController.dispose();
    _gstinController.dispose();
    _creditLimitController.dispose();
    _openingBalanceController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final creditLimitPaise = _creditLimitController.text.trim().isEmpty
        ? 0
        : Money.tryParseRupeesToPaise(_creditLimitController.text) ?? 0;
    final openingBalancePaise = _openingBalanceController.text.trim().isEmpty
        ? 0
        : Money.tryParseRupeesToPaise(_openingBalanceController.text) ?? 0;

    final gstinText = _gstinController.text.trim().toUpperCase();
    final addressText = _addressController.text.trim();
    final remarksText = _remarksController.text.trim();

    setState(() => _saving = true);

    try {
      final existing = widget.customer;
      final payload = (existing ??
              Customer(
                id: '',
                shopId: MockPartiesStore.sampleShopId,
                name: '',
                mobile: '',
              ))
          .copyWith(
        name: _nameController.text.trim(),
        mobile: _mobileController.text.trim(),
        address: addressText.isEmpty ? null : addressText,
        customerType: _customerType,
        gstin: gstinText.isEmpty ? null : gstinText,
        creditLimitPaise: creditLimitPaise,
        openingBalancePaise:
            existing != null ? existing.openingBalancePaise : openingBalancePaise,
        remarks: remarksText.isEmpty ? null : remarksText,
      );

      final saved = widget.isEditing
          ? await _repository.updateCustomer(payload)
          : await _repository.createCustomer(payload);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEditing ? 'Customer updated' : 'Customer saved',
          ),
        ),
      );
      Navigator.of(context).pop(saved);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save customer: $error')),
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
        title: Text(widget.isEditing ? 'Edit Customer' : 'Add Customer'),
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
                    labelText: 'Customer Name *',
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter customer name';
                    }
                    return null;
                  },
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
                Text(
                  'Customer Type',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: CustomerType.values.map((type) {
                    return ChoiceChip(
                      label: Text(type.label),
                      selected: _customerType == type,
                      onSelected: _saving
                          ? null
                          : (_) => setState(() => _customerType = type),
                    );
                  }).toList(),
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
                  controller: _creditLimitController,
                  labelText: 'Credit Limit (Optional)',
                  hintText: '0.00',
                ),
                const SizedBox(height: 12),
                AmountInput(
                  controller: _openingBalanceController,
                  labelText: 'Opening Balance (Optional)',
                  hintText: '0.00',
                  // TEMPORARY: confirm with Intern 3 whether opening balance can
                  // be edited after customer creation.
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
