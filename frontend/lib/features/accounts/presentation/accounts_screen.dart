import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/unauthorized_session_handler.dart';
import '../../../core/design/app_colors.dart';
import '../../../core/design/app_spacing.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/stitch_components.dart';
import '../data/account_models.dart';
import '../data/account_repository.dart';

enum AccountKind { customers, suppliers }

class AccountsScreen extends ConsumerStatefulWidget {
  const AccountsScreen({required this.kind, super.key});

  final AccountKind kind;

  @override
  ConsumerState<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends ConsumerState<AccountsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  late AccountKind _activeKind;
  final _searchController = TextEditingController();
  List<CustomerAccount> _customers = const [];
  List<SupplierAccount> _suppliers = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _activeKind = widget.kind;
    _tabs = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.kind == AccountKind.customers ? 0 : 1,
    );
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repository = ref.read(accountRepositoryProvider);
      if (_activeKind == AccountKind.customers) {
        _customers = await repository.listCustomers(
          search: _searchController.text,
          isActive: true,
        );
      } else {
        _suppliers = await repository.listSuppliers(
          search: _searchController.text,
          isActive: true,
        );
      }
    } on Object catch (error) {
      handleUnauthorizedSession(ref, error);
      _error =
          error is ApiException ? error.message : 'Could not load accounts.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createAccount() async {
    if (_activeKind == AccountKind.customers) {
      final values = await showDialog<Map<String, Object?>>(
        context: context,
        builder: (context) => const _CustomerEditor(),
      );
      if (values == null) return;
      try {
        await ref.read(accountRepositoryProvider).createCustomer(values);
        await _load();
      } on Object catch (error) {
        _showError(error);
      }
    } else {
      final values = await showDialog<Map<String, Object?>>(
        context: context,
        builder: (context) => const _SupplierEditor(),
      );
      if (values == null) return;
      try {
        await ref.read(accountRepositoryProvider).createSupplier(values);
        await _load();
      } on Object catch (error) {
        _showError(error);
      }
    }
  }

  Future<void> _openCustomer(CustomerAccount customer) async {
    await showDialog<void>(
      context: context,
      builder: (context) => _CustomerDetail(customer: customer),
    );
  }

  Future<void> _openSupplier(SupplierAccount supplier) async {
    await showDialog<void>(
      context: context,
      builder: (context) => _SupplierDetail(supplier: supplier),
    );
  }

  void _showError(Object error) {
    handleUnauthorizedSession(ref, error);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error is ApiException ? error.message : 'The request failed.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 840;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _loading ? null : _createAccount,
        icon: const Icon(Icons.add),
        label: Text(
          _activeKind == AccountKind.customers
              ? 'New customer'
              : 'New supplier',
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: EdgeInsets.all(wide ? AppSpacing.xl : AppSpacing.lg),
          children: [
            StitchPageHeader(
              title: 'Accounts',
              subtitle: 'Customers & suppliers',
            ),
            const SizedBox(height: AppSpacing.md),
            TabBar(
              controller: _tabs,
              onTap: (index) {
                setState(() {
                  _activeKind = index == 0
                      ? AccountKind.customers
                      : AccountKind.suppliers;
                });
                _load();
              },
              tabs: const [
                Tab(text: 'Customers'),
                Tab(text: 'Suppliers'),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _searchController,
              onSubmitted: (_) => _load(),
              decoration: InputDecoration(
                labelText: 'Search name or mobile',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  onPressed: _load,
                  icon: const Icon(Icons.arrow_forward),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else if (_error != null)
              StitchSurface(
                child: Column(
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    TextButton(onPressed: _load, child: const Text('Try again')),
                  ],
                ),
              )
            else if (_activeKind == AccountKind.customers)
              if (_customers.isEmpty)
                const StitchSurface(
                  child: Text(
                    'No active customers found.',
                    textAlign: TextAlign.center,
                  ),
                )
              else
                for (final customer in _customers)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: _AccountCard(
                      title: customer.name,
                      subtitle: customer.mobileNumber ?? customer.customerType,
                      amount: customer.outstandingBalance,
                      tone: customer.isOverCreditLimit
                          ? StitchStatusTone.warning
                          : StitchStatusTone.neutral,
                      status: customer.isOverCreditLimit
                          ? 'Over credit limit'
                          : 'Outstanding',
                      onTap: () => _openCustomer(customer),
                    ),
                  )
            else if (_suppliers.isEmpty)
              const StitchSurface(
                child: Text(
                  'No active suppliers found.',
                  textAlign: TextAlign.center,
                ),
              )
            else
              for (final supplier in _suppliers)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _AccountCard(
                    title: supplier.name,
                    subtitle:
                        supplier.contactPerson ?? supplier.mobileNumber ?? 'Supplier',
                    amount: supplier.outstandingBalance,
                    tone: StitchStatusTone.neutral,
                    status: 'Outstanding',
                    onTap: () => _openSupplier(supplier),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.status,
    required this.tone,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String amount;
  final String status;
  final StitchStatusTone tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: StitchSurface(
        child: Row(
          children: [
            const CircleAvatar(
              backgroundColor: AppColors.sage,
              foregroundColor: AppColors.primary,
              child: Icon(Icons.person_outline),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(_money(amount),
                    style: Theme.of(context).textTheme.titleMedium),
                StitchStatusBadge(label: status, tone: tone),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CustomerDetail extends ConsumerStatefulWidget {
  const _CustomerDetail({required this.customer});

  final CustomerAccount customer;

  @override
  ConsumerState<_CustomerDetail> createState() => _CustomerDetailState();
}

class _CustomerDetailState extends ConsumerState<_CustomerDetail> {
  bool _loading = true;
  List<LedgerEntry> _entries = const [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      _entries = await ref
          .read(accountRepositoryProvider)
          .customerLedger(widget.customer.id);
    } on Object catch (error) {
      _error =
          error is ApiException ? error.message : 'Could not load ledger.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pay() async {
    final values = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (context) => _PaymentEditor(
        outstanding: widget.customer.outstandingBalance,
      ),
    );
    if (values == null) return;
    try {
      await ref.read(accountRepositoryProvider).recordCustomerPayment(
            widget.customer.id,
            values,
          );
      await _load();
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ApiException ? error.message : 'Could not record payment.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final outstanding = double.tryParse(widget.customer.outstandingBalance) ?? 0;
    return AlertDialog(
      title: Text(widget.customer.name),
      content: SizedBox(
        width: 700,
        child: _loading
            ? const SizedBox(
                height: 180,
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            : _error != null
            ? Text(_error!)
            : SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    StitchSurface(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Outstanding'),
                          Text(_money(widget.customer.outstandingBalance)),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    for (final entry in _entries.take(20))
                      ListTile(
                        title: Text(entry.description),
                        subtitle: entry.reference == null
                            ? null
                            : Text(entry.reference!),
                        trailing: Text(
                          entry.debit != '0'
                              ? 'Dr ${_money(entry.debit)}'
                              : 'Cr ${_money(entry.credit)}',
                        ),
                      ),
                  ],
                ),
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        if (outstanding > 0)
          FilledButton(onPressed: _pay, child: const Text('Record payment')),
      ],
    );
  }
}

class _SupplierDetail extends ConsumerStatefulWidget {
  const _SupplierDetail({required this.supplier});

  final SupplierAccount supplier;

  @override
  ConsumerState<_SupplierDetail> createState() => _SupplierDetailState();
}

class _SupplierDetailState extends ConsumerState<_SupplierDetail> {
  bool _loading = true;
  List<LedgerEntry> _entries = const [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      _entries = await ref
          .read(accountRepositoryProvider)
          .supplierLedger(widget.supplier.id);
    } on Object catch (error) {
      _error =
          error is ApiException ? error.message : 'Could not load ledger.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pay() async {
    final values = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (context) => _PaymentEditor(
        outstanding: widget.supplier.outstandingBalance,
      ),
    );
    if (values == null) return;
    try {
      await ref.read(accountRepositoryProvider).recordSupplierPayment(
            widget.supplier.id,
            values,
          );
      await _load();
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ApiException ? error.message : 'Could not record payment.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final outstanding =
        double.tryParse(widget.supplier.outstandingBalance) ?? 0;
    return AlertDialog(
      title: Text(widget.supplier.name),
      content: SizedBox(
        width: 700,
        child: _loading
            ? const SizedBox(
                height: 180,
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            : _error != null
            ? Text(_error!)
            : SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    StitchSurface(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Outstanding'),
                          Text(_money(widget.supplier.outstandingBalance)),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    for (final entry in _entries.take(20))
                      ListTile(
                        title: Text(entry.description),
                        subtitle: entry.reference == null
                            ? null
                            : Text(entry.reference!),
                        trailing: Text(
                          entry.credit != '0'
                              ? 'Cr ${_money(entry.credit)}'
                              : 'Dr ${_money(entry.debit)}',
                        ),
                      ),
                  ],
                ),
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        if (outstanding > 0)
          FilledButton(onPressed: _pay, child: const Text('Record payment')),
      ],
    );
  }
}

class _CustomerEditor extends StatefulWidget {
  const _CustomerEditor();

  @override
  State<_CustomerEditor> createState() => _CustomerEditorState();
}

class _CustomerEditorState extends State<_CustomerEditor> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _mobile = TextEditingController();
  final _address = TextEditingController();
  final _gstin = TextEditingController();
  final _creditLimit = TextEditingController();
  final _openingBalance = TextEditingController(text: '0');
  String _type = 'retail';

  @override
  void dispose() {
    _name.dispose();
    _mobile.dispose();
    _address.dispose();
    _gstin.dispose();
    _creditLimit.dispose();
    _openingBalance.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, <String, Object?>{
      'name': _name.text.trim(),
      'mobile_number':
          _mobile.text.trim().isEmpty ? null : _mobile.text.trim(),
      'address':
          _address.text.trim().isEmpty ? null : _address.text.trim(),
      'customer_type': _type,
      'gstin': _gstin.text.trim().isEmpty
          ? null
          : _gstin.text.trim().toUpperCase(),
      'credit_limit':
          _creditLimit.text.trim().isEmpty ? null : _creditLimit.text.trim(),
      'opening_balance':
          _openingBalance.text.trim().isEmpty ? '0' : _openingBalance.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New customer'),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Customer name'),
                  validator: (value) =>
                      value == null || value.trim().isEmpty
                      ? 'Enter a name'
                      : null,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _mobile,
                  decoration: const InputDecoration(labelText: 'Mobile number'),
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _address,
                  decoration: const InputDecoration(labelText: 'Address'),
                  maxLines: 2,
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<String>(
                  initialValue: _type,
                  decoration: const InputDecoration(labelText: 'Customer type'),
                  items: const [
                    DropdownMenuItem(value: 'retail', child: Text('Retail')),
                    DropdownMenuItem(
                      value: 'wholesale',
                      child: Text('Wholesale'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _type = value);
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _gstin,
                  maxLength: 15,
                  decoration: const InputDecoration(labelText: 'GSTIN'),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _creditLimit,
                        decoration:
                            const InputDecoration(labelText: 'Credit limit'),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: TextFormField(
                        controller: _openingBalance,
                        decoration:
                            const InputDecoration(labelText: 'Opening balance'),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Save customer')),
      ],
    );
  }
}

class _SupplierEditor extends StatefulWidget {
  const _SupplierEditor();

  @override
  State<_SupplierEditor> createState() => _SupplierEditorState();
}

class _SupplierEditorState extends State<_SupplierEditor> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _contact = TextEditingController();
  final _mobile = TextEditingController();
  final _address = TextEditingController();
  final _gstin = TextEditingController();
  final _openingBalance = TextEditingController(text: '0');

  @override
  void dispose() {
    _name.dispose();
    _contact.dispose();
    _mobile.dispose();
    _address.dispose();
    _gstin.dispose();
    _openingBalance.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, <String, Object?>{
      'name': _name.text.trim(),
      'contact_person':
          _contact.text.trim().isEmpty ? null : _contact.text.trim(),
      'mobile_number':
          _mobile.text.trim().isEmpty ? null : _mobile.text.trim(),
      'address':
          _address.text.trim().isEmpty ? null : _address.text.trim(),
      'gstin': _gstin.text.trim().isEmpty
          ? null
          : _gstin.text.trim().toUpperCase(),
      'opening_balance':
          _openingBalance.text.trim().isEmpty ? '0' : _openingBalance.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New supplier'),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Supplier name'),
                  validator: (value) =>
                      value == null || value.trim().isEmpty
                      ? 'Enter a name'
                      : null,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _contact,
                  decoration: const InputDecoration(labelText: 'Contact person'),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _mobile,
                  decoration: const InputDecoration(labelText: 'Mobile number'),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _address,
                  decoration: const InputDecoration(labelText: 'Address'),
                  maxLines: 2,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _gstin,
                  maxLength: 15,
                  decoration: const InputDecoration(labelText: 'GSTIN'),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _openingBalance,
                  decoration:
                      const InputDecoration(labelText: 'Opening balance'),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Save supplier')),
      ],
    );
  }
}

class _PaymentEditor extends StatefulWidget {
  const _PaymentEditor({required this.outstanding});

  final String outstanding;

  @override
  State<_PaymentEditor> createState() => _PaymentEditorState();
}

class _PaymentEditorState extends State<_PaymentEditor> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _reference = TextEditingController();
  String _mode = 'cash';

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, <String, Object?>{
      'amount': _amount.text.trim(),
      'payment_mode': _mode,
      'reference':
          _reference.text.trim().isEmpty ? null : _reference.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Record payment'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Outstanding: ${_money(widget.outstanding)}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _amount,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Amount'),
                validator: (value) {
                  final amount = double.tryParse(value?.trim() ?? '');
                  if (amount == null || amount <= 0) {
                    return 'Enter a positive amount';
                  }
                  final outstanding =
                      double.tryParse(widget.outstanding) ?? 0;
                  if (amount > outstanding) {
                    return 'Amount exceeds outstanding';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              DropdownButtonFormField<String>(
                initialValue: _mode,
                decoration: const InputDecoration(labelText: 'Payment mode'),
                items: const [
                  DropdownMenuItem(value: 'cash', child: Text('Cash')),
                  DropdownMenuItem(value: 'upi', child: Text('UPI')),
                  DropdownMenuItem(value: 'card', child: Text('Card')),
                  DropdownMenuItem(
                    value: 'bank_transfer',
                    child: Text('Bank transfer'),
                  ),
                  DropdownMenuItem(value: 'other', child: Text('Other')),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _mode = value);
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _reference,
                decoration: const InputDecoration(labelText: 'Reference'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Record')),
      ],
    );
  }
}

String _money(String value) {
  final normalized = value.replaceAll(',', '');
  final parts = normalized.split('.');
  final whole = parts.first;
  final fraction = parts.length > 1
      ? parts[1].padRight(2, '0').substring(0, 2)
      : '00';
  final sign = whole.startsWith('-');
  final digits = sign ? whole.substring(1) : whole;
  var rest = digits;
  if (rest.length <= 3) return '${sign ? '-' : ''}₹$rest.$fraction';
  final lastThree = rest.substring(rest.length - 3);
  rest = rest.substring(0, rest.length - 3);
  final groups = <String>[];
  while (rest.length > 2) {
    groups.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) groups.insert(0, rest);
  return '${sign ? '-' : ''}₹${groups.join(',')},$lastThree.$fraction';
}
