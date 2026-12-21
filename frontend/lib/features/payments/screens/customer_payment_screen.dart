import 'package:flutter/material.dart';

import '../../customers/models/customer.dart';
import '../../customers/repositories/customer_repository.dart';
import '../../customers/widgets/customer_picker.dart';
import '../../shared/utils/money.dart';
import '../../shared/widgets/amount_input.dart';
import '../../shared/widgets/form_action_bar.dart';
import '../../shared/widgets/outstanding_badge.dart';
import '../models/customer_payment.dart';
import '../models/payment_mode.dart';
import '../repositories/payment_repository.dart';
import '../widgets/payment_mode_selector.dart';

/// Records a full or partial payment received from a customer.
class CustomerPaymentScreen extends StatefulWidget {
  const CustomerPaymentScreen({
    super.key,
    this.initialCustomer,
    this.paymentRepository,
    this.customerRepository,
    // TEMPORARY: Confirm overpayment rule with team; defaults to blocking
    // payments above current outstanding.
    this.allowOverpayment = false,
  });

  final Customer? initialCustomer;
  final PaymentRepository? paymentRepository;
  final CustomerRepository? customerRepository;
  final bool allowOverpayment;

  @override
  State<CustomerPaymentScreen> createState() => _CustomerPaymentScreenState();
}

class _CustomerPaymentScreenState extends State<CustomerPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  late final PaymentRepository _paymentRepository;
  late final CustomerRepository _customerRepository;

  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _referenceController = TextEditingController();
  final TextEditingController _remarksController = TextEditingController();

  Customer? _selectedCustomer;
  DateTime _paymentDate = DateTime.now();
  PaymentMode _paymentMode = PaymentMode.cash;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _paymentRepository = widget.paymentRepository ?? createPaymentRepository();
    _customerRepository =
        widget.customerRepository ?? createCustomerRepository();
    _selectedCustomer = widget.initialCustomer;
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

  Future<void> _refreshSelectedCustomer(String customerId) async {
    try {
      final fresh = await _customerRepository.getCustomerById(customerId);
      if (mounted) {
        setState(() => _selectedCustomer = fresh);
      }
    } catch (_) {
      // Keep current selection if refresh fails.
    }
  }

  Future<void> _submit() async {
    final customer = _selectedCustomer;
    if (customer == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a customer')),
      );
      return;
    }
    if (!widget.allowOverpayment && customer.currentOutstandingPaise <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Customer has no outstanding balance to pay'),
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
      final payment = CustomerPayment(
        id: '',
        shopId: customer.shopId,
        customerId: customer.id,
        customerName: customer.name,
        amountPaise: amountPaise,
        paymentDate: _paymentDate,
        paymentMode: _paymentMode,
        transactionReference: refText.isEmpty ? null : refText,
        remarks: remarksText.isEmpty ? null : remarksText,
      );

      final saved = await _paymentRepository.recordCustomerPayment(payment);
      final updatedCustomer =
          await _customerRepository.getCustomerById(customer.id);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Customer payment saved')),
      );
      Navigator.of(context).pop(
        CustomerPaymentResult(payment: saved, updatedCustomer: updatedCustomer),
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
    final customer = _selectedCustomer;
    final outstanding = customer?.currentOutstandingPaise ?? 0;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: true,
        title: const Text('Receive Customer Payment'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CustomerPicker(
                  selectedCustomer: customer,
                  repository: _customerRepository,
                  allowWalkIn: false,
                  onChanged: (picked) {
                    setState(() => _selectedCustomer = picked);
                    if (picked != null) {
                      _refreshSelectedCustomer(picked.id);
                    }
                  },
                ),
                if (customer != null) ...[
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
                          OutstandingBadge(
                            amountPaise: outstanding,
                            isOverdue: customer.overdueAmountPaise > 0,
                          ),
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
                    if (customer != null && outstanding > 0) ...[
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
                    hintText: 'UPI ref, cheque or receipt number',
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

/// Result returned when a customer payment is recorded successfully.
class CustomerPaymentResult {
  const CustomerPaymentResult({
    required this.payment,
    required this.updatedCustomer,
  });

  final CustomerPayment payment;
  final Customer updatedCustomer;
}
