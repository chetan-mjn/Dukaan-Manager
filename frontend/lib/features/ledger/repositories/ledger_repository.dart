import '../../customers/models/customer.dart';
import '../../module_config.dart';
import '../../suppliers/models/supplier.dart';
import '../models/ledger_entry.dart';
import 'mock_parties_store.dart';

/// Contract for customer/supplier ledgers and outstanding balance reports.
abstract class LedgerRepository {
  Future<List<LedgerEntry>> getCustomerLedger(String customerId);
  Future<List<LedgerEntry>> getSupplierLedger(String supplierId);
  Future<List<Customer>> getCustomerOutstandingReport({bool onlyPositive = true});
  Future<List<Supplier>> getSupplierOutstandingReport({bool onlyPositive = true});
}

/// Factory returning either the mock or API repository based on
/// [DukaanPartiesConfig.useMockData].
LedgerRepository createLedgerRepository() {
  return DukaanPartiesConfig.useMockData
      ? MockLedgerRepository()
      : ApiLedgerRepository();
}

/// TEMPORARY mock implementation backed by [MockPartiesStore].
class MockLedgerRepository implements LedgerRepository {
  MockLedgerRepository({MockPartiesStore? store})
      : _store = store ?? MockPartiesStore.instance;

  final MockPartiesStore _store;

  @override
  Future<List<LedgerEntry>> getCustomerLedger(String customerId) async {
    return _ledgerFor(LedgerPartyType.customer, customerId);
  }

  @override
  Future<List<LedgerEntry>> getSupplierLedger(String supplierId) async {
    return _ledgerFor(LedgerPartyType.supplier, supplierId);
  }

  List<LedgerEntry> _ledgerFor(LedgerPartyType partyType, String partyId) {
    final entries = _store.ledgerEntries
        .where((e) => e.partyType == partyType && e.partyId == partyId)
        .toList();
    entries.sort((a, b) => a.entryDate.compareTo(b.entryDate));
    return entries;
  }

  @override
  Future<List<Customer>> getCustomerOutstandingReport({
    bool onlyPositive = true,
  }) async {
    final list = _store.customers.where((c) {
      if (!c.isActive) return false;
      return !onlyPositive || c.currentOutstandingPaise > 0;
    }).toList();
    list.sort(
      (a, b) => b.currentOutstandingPaise.compareTo(a.currentOutstandingPaise),
    );
    return list;
  }

  @override
  Future<List<Supplier>> getSupplierOutstandingReport({
    bool onlyPositive = true,
  }) async {
    final list = _store.suppliers.where((s) {
      if (!s.isActive) return false;
      return !onlyPositive || s.currentOutstandingPaise > 0;
    }).toList();
    list.sort(
      (a, b) => b.currentOutstandingPaise.compareTo(a.currentOutstandingPaise),
    );
    return list;
  }
}

/// TEMPORARY REST API stub until Intern 3 publishes ledger/report endpoints.
class ApiLedgerRepository implements LedgerRepository {
  // TEMPORARY endpoints; confirm with Intern 3.
  static const String customersPath = '/api/v1/customers';
  static const String suppliersPath = '/api/v1/suppliers';
  static const String reportsPath = '/api/v1/reports';

  @override
  Future<List<LedgerEntry>> getCustomerLedger(String customerId) {
    throw UnimplementedError(
      'GET $customersPath/$customerId/ledger pending Intern 3 API contract.',
    );
  }

  @override
  Future<List<LedgerEntry>> getSupplierLedger(String supplierId) {
    throw UnimplementedError(
      'GET $suppliersPath/$supplierId/ledger pending Intern 3 API contract.',
    );
  }

  @override
  Future<List<Customer>> getCustomerOutstandingReport({
    bool onlyPositive = true,
  }) {
    throw UnimplementedError(
      'GET $reportsPath/customer-outstanding pending Intern 3 API contract.',
    );
  }

  @override
  Future<List<Supplier>> getSupplierOutstandingReport({
    bool onlyPositive = true,
  }) {
    throw UnimplementedError(
      'GET $reportsPath/supplier-outstanding pending Intern 3 API contract.',
    );
  }
}
