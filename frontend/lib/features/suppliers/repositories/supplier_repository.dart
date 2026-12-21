import '../../ledger/models/ledger_entry.dart';
import '../../ledger/repositories/mock_parties_store.dart';
import '../../module_config.dart';
import '../models/supplier.dart';

/// Contract for supplier data operations.
abstract class SupplierRepository {
  Future<List<Supplier>> listSuppliers({String query = '', bool activeOnly = true});
  Future<Supplier> getSupplierById(String supplierId);
  Future<Supplier> createSupplier(Supplier supplier);
  Future<Supplier> updateSupplier(Supplier supplier);
}

/// Factory returning either the mock or API repository based on
/// [DukaanPartiesConfig.useMockData].
SupplierRepository createSupplierRepository() {
  return DukaanPartiesConfig.useMockData
      ? MockSupplierRepository()
      : ApiSupplierRepository();
}

/// TEMPORARY mock implementation for offline/early UI development.
class MockSupplierRepository implements SupplierRepository {
  MockSupplierRepository({MockPartiesStore? store})
      : _store = store ?? MockPartiesStore.instance;

  final MockPartiesStore _store;

  @override
  Future<List<Supplier>> listSuppliers({
    String query = '',
    bool activeOnly = true,
  }) async {
    final normalized = query.trim().toLowerCase();
    return _store.suppliers.where((s) {
      if (activeOnly && !s.isActive) return false;
      if (normalized.isEmpty) return true;
      return s.name.toLowerCase().contains(normalized) ||
          s.mobile.toLowerCase().contains(normalized) ||
          (s.contactPerson?.toLowerCase().contains(normalized) ?? false);
    }).toList();
  }

  @override
  Future<Supplier> getSupplierById(String supplierId) async {
    return _store.suppliers.firstWhere(
      (s) => s.id == supplierId,
      orElse: () => throw StateError('Supplier not found: $supplierId'),
    );
  }

  @override
  Future<Supplier> createSupplier(Supplier supplier) async {
    final created = supplier.copyWith(
      id: supplier.id.isEmpty ? _store.nextId('sup') : supplier.id,
      shopId: supplier.shopId.isEmpty
          ? MockPartiesStore.sampleShopId
          : supplier.shopId,
      currentOutstandingPaise: supplier.openingBalancePaise,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    _store.suppliers.add(created);

    if (created.openingBalancePaise != 0) {
      _store.ledgerEntries.add(
        LedgerEntry(
          id: _store.nextId('led'),
          shopId: created.shopId,
          partyType: LedgerPartyType.supplier,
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
  Future<Supplier> updateSupplier(Supplier supplier) async {
    final index = _store.suppliers.indexWhere((s) => s.id == supplier.id);
    if (index == -1) {
      throw StateError('Supplier not found: ${supplier.id}');
    }
    final updated = supplier.copyWith(updatedAt: DateTime.now());
    _store.suppliers[index] = updated;
    return updated;
  }
}

/// TEMPORARY REST API stub until Intern 3 publishes supplier endpoints and
/// Intern 1 provides the authenticated HTTP client.
class ApiSupplierRepository implements SupplierRepository {
  // TEMPORARY endpoints; confirm with Intern 3.
  static const String basePath = '/api/v1/suppliers';

  @override
  Future<List<Supplier>> listSuppliers({
    String query = '',
    bool activeOnly = true,
  }) {
    throw UnimplementedError(
      'GET $basePath pending Intern 3 API contract and Intern 1 HTTP client.',
    );
  }

  @override
  Future<Supplier> getSupplierById(String supplierId) {
    throw UnimplementedError(
      'GET $basePath/$supplierId pending Intern 3 API contract.',
    );
  }

  @override
  Future<Supplier> createSupplier(Supplier supplier) {
    throw UnimplementedError(
      'POST $basePath pending Intern 3 API contract.',
    );
  }

  @override
  Future<Supplier> updateSupplier(Supplier supplier) {
    throw UnimplementedError(
      'PUT $basePath/${supplier.id} pending Intern 3 API contract.',
    );
  }
}
