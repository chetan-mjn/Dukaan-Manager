import 'package:flutter/material.dart';

import '../../shared/utils/money.dart';
import '../../shared/widgets/amount_input.dart';
import '../../shared/widgets/form_action_bar.dart';
import '../../shared/widgets/outstanding_badge.dart';
import '../../suppliers/models/supplier.dart';
import '../../suppliers/repositories/supplier_repository.dart';
import '../../suppliers/widgets/supplier_picker.dart';
import '../models/payment_mode.dart';
import '../models/supplier_payment.dart';
import '../repositories/payment_repository.dart';
import '../widgets/payment_mode_selector.dart';

/// Records a full or partial payment made to a supplier.
class SupplierPaymentScreen extends StatefulWidget {
  const SupplierPaymentScreen({
    super.key,
    this.initialSupplier,
    this.paymentRepository,
    this.supplierRepository,
    // TEMPORARY: Confirm overpayment rule with team; defaults to blocking
    // payments above current outstanding.
    this.allowOverpayment = false,
  });

  final Supplier? initialSupplier;
  final PaymentRepository? paymentRepository;
  final SupplierRepository? supplierRepository;
  final bool allowOverpayment;

  @override
  State<SupplierPaymentScreen> createState() => _SupplierPaymentScreenState();
}

class _SupplierPaymentScreenState extends State<SupplierPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  late final PaymentRepository _paymentRepository;
  late final SupplierRepository _supplierRepository;

  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _referenceController = TextEditingController();
  final TextEditingController _remarksController = TextEditingController();

  Supplier? _selectedSupplier;
  DateTime _paymentDate = DateTime.now();
  PaymentMode _paymentMode = PaymentMode.cash;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _paymentRepository = widget.paymentRepository ?? createPaymentRepository();
    _supplierRepository =
        widget.supplierRepository ?? createSupplierRepository();
    _selectedSupplier = widget.initialSupplier;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _referenceController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _paymentDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _paymentDate = picked);
    }
  }

  Future<void> _refreshSelectedSupplier(String supplierId) async {
    try {
      final fresh = await _supplierRepository.getSupplierById(supplierId);
      if (mounted) {
        setState(() => _selectedSupplier = fresh);
      }
    } catch (_) {
      // Keep current selection if refresh fails.
    }
  }

  Future<void> _submit() async {
    final supplier = _selectedSupplier;
    if (supplier == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a supplier')),
      );
      return;
    }
    if (!widget.allowOverpayment && supplier.currentOutstandingPaise <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Supplier has no outstanding balance to pay'),
        ),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    final amountPaise =
        Money.tryParseRupeesToPaise(_amountController.text) ?? 0;
    final refText = _referenceController.text.trim();
    final remarksText = _remarksController.text.trim();

    setState(() => _saving = true);

    try {
      final payment = SupplierPayment(
        id: '',
        shopId: supplier.shopId,
        supplierId: supplier.id,
        supplierName: supplier.name,
        amountPaise: amountPaise,
        paymentDate: _paymentDate,
        paymentMode: _paymentMode,
        transactionReference: refText.isEmpty ? null : refText,
        remarks: remarksText.isEmpty ? null : remarksText,
      );

      final saved = await _paymentRepository.recordSupplierPayment(payment);
      final updatedSupplier =
          await _supplierRepository.getSupplierById(supplier.id);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Supplier payment saved')),
      );
      Navigator.of(context).pop(
        SupplierPaymentResult(payment: saved, updatedSupplier: updatedSupplier),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to record payment: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  String _formatDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d/$m/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final supplier = _selectedSupplier;
    final outstanding = supplier?.currentOutstandingPaise ?? 0;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: true,
        title: const Text('Make Supplier Payment'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SupplierPicker(
                  selectedSupplier: supplier,
                  repository: _supplierRepository,
                  onChanged: (picked) {
                    setState(() => _selectedSupplier = picked);
                    _refreshSelectedSupplier(picked.id);
                  },
                ),
                if (supplier != null) ...[
                  const SizedBox(height: 12),
                  Card(
                    elevation: 1,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Current Outstanding'),
                              const SizedBox(height: 4),
                              Text(
                                Money.formatPaise(outstanding),
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: outstanding > 0
                                          ? Colors.red.shade700
                                          : Colors.green.shade700,
                                    ),
                              ),
                            ],
                          ),
                          OutstandingBadge(amountPaise: outstanding),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: AmountInput(
                        controller: _amountController,
                        labelText: 'Payment Amount *',
                        allowZero: false,
                        maxPaise: !widget.allowOverpayment && outstanding > 0
                            ? outstanding
                            : null,
                        enabled: !_saving,
                      ),
                    ),
                    if (supplier != null && outstanding > 0) ...[
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 56,
                        child: OutlinedButton(
                          onPressed: _saving
                              ? null
                              : () {
                                  _amountController.text =
                                      Money.paiseToInputString(outstanding);
                                },
                          child: const Text('Pay Full'),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: _saving ? null : _pickDate,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Payment Date',
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.calendar_today),
                    ),
                    child: Text(_formatDate(_paymentDate)),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Payment Mode',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                PaymentModeSelector(
                  selectedMode: _paymentMode,
                  enabled: !_saving,
                  onChanged: (mode) => setState(() => _paymentMode = mode),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _referenceController,
                  enabled: !_saving,
                  decoration: const InputDecoration(
                    labelText: 'Transaction Reference (Optional)',
                    hintText: 'NEFT, UPI ref or receipt number',
                    prefixIcon: Icon(Icons.tag),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _remarksController,
                  enabled: !_saving,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Remarks (Optional)',
                    prefixIcon: Icon(Icons.notes_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 24),
                FormActionBar(
                  saveLabel: 'Save Payment',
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

/// Result returned when a supplier payment is recorded successfully.
class SupplierPaymentResult {
  const SupplierPaymentResult({
    required this.payment,
    required this.updatedSupplier,
  });

  final SupplierPayment payment;
  final Supplier updatedSupplier;
}
