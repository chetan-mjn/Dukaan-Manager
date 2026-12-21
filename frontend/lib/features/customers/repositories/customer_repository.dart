import '../../ledger/models/ledger_entry.dart';
import '../../ledger/repositories/mock_parties_store.dart';
import '../../module_config.dart';
import '../models/customer.dart';

/// Contract for customer data operations.
abstract class CustomerRepository {
  Future<List<Customer>> listCustomers({String query = '', bool activeOnly = true});
  Future<Customer> getCustomerById(String customerId);
  Future<Customer> createCustomer(Customer customer);
  Future<Customer> updateCustomer(Customer customer);
}

/// Factory returning either the mock or API repository based on
/// [DukaanPartiesConfig.useMockData].
CustomerRepository createCustomerRepository() {
  return DukaanPartiesConfig.useMockData
      ? MockCustomerRepository()
      : ApiCustomerRepository();
}

/// TEMPORARY mock implementation for offline/early UI development.
class MockCustomerRepository implements CustomerRepository {
  MockCustomerRepository({MockPartiesStore? store})
      : _store = store ?? MockPartiesStore.instance;

  final MockPartiesStore _store;

  @override
  Future<List<Customer>> listCustomers({
    String query = '',
    bool activeOnly = true,
  }) async {
    final normalized = query.trim().toLowerCase();
    return _store.customers.where((c) {
      if (activeOnly && !c.isActive) return false;
      if (normalized.isEmpty) return true;
      return c.name.toLowerCase().contains(normalized) ||
          c.mobile.toLowerCase().contains(normalized);
    }).toList();
  }

  @override
  Future<Customer> getCustomerById(String customerId) async {
    return _store.customers.firstWhere(
      (c) => c.id == customerId,
      orElse: () => throw StateError('Customer not found: $customerId'),
    );
  }

  @override
  Future<Customer> createCustomer(Customer customer) async {
    final created = customer.copyWith(
      id: customer.id.isEmpty ? _store.nextId('cust') : customer.id,
      shopId: customer.shopId.isEmpty
          ? MockPartiesStore.sampleShopId
          : customer.shopId,
      currentOutstandingPaise: customer.openingBalancePaise,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    _store.customers.add(created);

    if (created.openingBalancePaise != 0) {
      _store.ledgerEntries.add(
        LedgerEntry(
          id: _store.nextId('led'),
          shopId: created.shopId,
          partyType: LedgerPartyType.customer,
          partyId: created.id,
          entryType: LedgerEntryType.openingBalance,
          debitPaise: created.openingBalancePaise,
          creditPaise: 0,
          runningBalancePaise: created.openingBalancePaise,
          entryDate: DateTime.now(),
          description: 'Opening balance',
        ),
      );
    }
    return created;
  }

  @override
  Future<Customer> updateCustomer(Customer customer) async {
    final index = _store.customers.indexWhere((c) => c.id == customer.id);
    if (index == -1) {
      throw StateError('Customer not found: ${customer.id}');
    }
    final updated = customer.copyWith(updatedAt: DateTime.now());
    _store.customers[index] = updated;
    return updated;
  }
}

/// TEMPORARY REST API stub until Intern 3 publishes customer endpoints and
/// Intern 1 provides the authenticated HTTP client.
class ApiCustomerRepository implements CustomerRepository {
  // TEMPORARY endpoints; confirm with Intern 3.
  static const String basePath = '/api/v1/customers';

  @override
  Future<List<Customer>> listCustomers({
    String query = '',
    bool activeOnly = true,
  }) {
    throw UnimplementedError(
      'GET $basePath pending Intern 3 API contract and Intern 1 HTTP client.',
    );
  }

  @override
  Future<Customer> getCustomerById(String customerId) {
    throw UnimplementedError(
      'GET $basePath/$customerId pending Intern 3 API contract.',
    );
  }

  @override
  Future<Customer> createCustomer(Customer customer) {
    throw UnimplementedError(
      'POST $basePath pending Intern 3 API contract.',
    );
  }

  @override
  Future<Customer> updateCustomer(Customer customer) {
    throw UnimplementedError(
      'PUT $basePath/${customer.id} pending Intern 3 API contract.',
    );
  }
}
