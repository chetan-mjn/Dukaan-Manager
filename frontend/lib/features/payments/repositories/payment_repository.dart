import '../../ledger/models/ledger_entry.dart';
import '../../ledger/repositories/mock_parties_store.dart';
import '../../module_config.dart';
import '../models/customer_payment.dart';
import '../models/supplier_payment.dart';

/// Contract for recording and listing customer and supplier payments.
abstract class PaymentRepository {
  Future<List<CustomerPayment>> listCustomerPayments({String? customerId});
  Future<CustomerPayment> recordCustomerPayment(CustomerPayment payment);
  Future<List<SupplierPayment>> listSupplierPayments({String? supplierId});
  Future<SupplierPayment> recordSupplierPayment(SupplierPayment payment);
}

/// Factory returning either the mock or API repository based on
/// [DukaanPartiesConfig.useMockData].
PaymentRepository createPaymentRepository() {
  return DukaanPartiesConfig.useMockData
      ? MockPaymentRepository()
      : ApiPaymentRepository();
}

/// TEMPORARY mock implementation that updates balances and ledger entries
/// atomically in memory to mirror backend transaction rules.
class MockPaymentRepository implements PaymentRepository {
  MockPaymentRepository({MockPartiesStore? store})
      : _store = store ?? MockPartiesStore.instance;

  final MockPartiesStore _store;

  @override
  Future<List<CustomerPayment>> listCustomerPayments({
    String? customerId,
  }) async {
    return _store.customerPayments.where((p) {
      if (customerId == null) return true;
      return p.customerId == customerId;
    }).toList();
  }

  @override
  Future<CustomerPayment> recordCustomerPayment(CustomerPayment payment) async {
    final idx = _store.customers.indexWhere((c) => c.id == payment.customerId);
    if (idx == -1) {
      throw StateError('Customer not found: ${payment.customerId}');
    }
    final customer = _store.customers[idx];
    final nextOutstanding =
        customer.currentOutstandingPaise - payment.amountPaise;

    final saved = CustomerPayment(
      id: payment.id.isEmpty ? _store.nextId('cpay') : payment.id,
      shopId: payment.shopId.isEmpty
          ? MockPartiesStore.sampleShopId
          : payment.shopId,
      customerId: payment.customerId,
      customerName: payment.customerName ?? customer.name,
      amountPaise: payment.amountPaise,
      paymentDate: payment.paymentDate,
      paymentMode: payment.paymentMode,
      transactionReference: payment.transactionReference,
      remarks: payment.remarks,
      createdAt: DateTime.now(),
    );
    _store.customerPayments.add(saved);

    _store.customers[idx] = customer.copyWith(
      totalPaymentsReceivedPaise:
          customer.totalPaymentsReceivedPaise + payment.amountPaise,
      currentOutstandingPaise: nextOutstanding,
      lastTransactionDate: payment.paymentDate,
      updatedAt: DateTime.now(),
    );

    _store.ledgerEntries.add(
      LedgerEntry(
        id: _store.nextId('led'),
        shopId: saved.shopId,
        partyType: LedgerPartyType.customer,
        partyId: saved.customerId,
        entryType: LedgerEntryType.customerPayment,
        referenceId: saved.id,
        debitPaise: 0,
        creditPaise: saved.amountPaise,
        runningBalancePaise: nextOutstanding,
        entryDate: saved.paymentDate,
        paymentMode: saved.paymentMode,
        description: saved.remarks ?? '${saved.paymentMode.label} payment',
        createdAt: DateTime.now(),
      ),
    );
    return saved;
  }

  @override
  Future<List<SupplierPayment>> listSupplierPayments({
    String? supplierId,
  }) async {
    return _store.supplierPayments.where((p) {
      if (supplierId == null) return true;
      return p.supplierId == supplierId;
    }).toList();
  }

  @override
  Future<SupplierPayment> recordSupplierPayment(SupplierPayment payment) async {
    final idx = _store.suppliers.indexWhere((s) => s.id == payment.supplierId);
    if (idx == -1) {
      throw StateError('Supplier not found: ${payment.supplierId}');
    }
    final supplier = _store.suppliers[idx];
    final nextOutstanding =
        supplier.currentOutstandingPaise - payment.amountPaise;

    final saved = SupplierPayment(
      id: payment.id.isEmpty ? _store.nextId('spay') : payment.id,
      shopId: payment.shopId.isEmpty
          ? MockPartiesStore.sampleShopId
          : payment.shopId,
      supplierId: payment.supplierId,
      supplierName: payment.supplierName ?? supplier.name,
      amountPaise: payment.amountPaise,
      paymentDate: payment.paymentDate,
      paymentMode: payment.paymentMode,
      transactionReference: payment.transactionReference,
      remarks: payment.remarks,
      createdAt: DateTime.now(),
    );
    _store.supplierPayments.add(saved);

    _store.suppliers[idx] = supplier.copyWith(
      totalPaymentsMadePaise:
          supplier.totalPaymentsMadePaise + payment.amountPaise,
      currentOutstandingPaise: nextOutstanding,
      lastTransactionDate: payment.paymentDate,
      updatedAt: DateTime.now(),
    );

    _store.ledgerEntries.add(
      LedgerEntry(
        id: _store.nextId('led'),
        shopId: saved.shopId,
        partyType: LedgerPartyType.supplier,
        partyId: saved.supplierId,
        entryType: LedgerEntryType.supplierPayment,
        referenceId: saved.id,
        debitPaise: 0,
        creditPaise: saved.amountPaise,
        runningBalancePaise: nextOutstanding,
        entryDate: saved.paymentDate,
        paymentMode: saved.paymentMode,
        description: saved.remarks ?? '${saved.paymentMode.label} payment',
        createdAt: DateTime.now(),
      ),
    );
    return saved;
  }
}

/// TEMPORARY REST API stub until Intern 3 publishes payment endpoints.
class ApiPaymentRepository implements PaymentRepository {
  // TEMPORARY endpoints; confirm with Intern 3.
  static const String customerPaymentsPath = '/api/v1/customer-payments';
  static const String supplierPaymentsPath = '/api/v1/supplier-payments';

  @override
  Future<List<CustomerPayment>> listCustomerPayments({String? customerId}) {
    throw UnimplementedError(
      'GET $customerPaymentsPath pending Intern 3 API contract.',
    );
  }

  @override
  Future<CustomerPayment> recordCustomerPayment(CustomerPayment payment) {
    throw UnimplementedError(
      'POST $customerPaymentsPath pending Intern 3 API contract.',
    );
  }

  @override
  Future<List<SupplierPayment>> listSupplierPayments({String? supplierId}) {
    throw UnimplementedError(
      'GET $supplierPaymentsPath pending Intern 3 API contract.',
    );
  }

  @override
  Future<SupplierPayment> recordSupplierPayment(SupplierPayment payment) {
    throw UnimplementedError(
      'POST $supplierPaymentsPath pending Intern 3 API contract.',
    );
  }
}
