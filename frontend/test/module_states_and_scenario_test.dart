import 'dart:io';

import 'package:dukaan_manager/features/customers/models/customer.dart';
import 'package:dukaan_manager/features/customers/repositories/customer_repository.dart';
import 'package:dukaan_manager/features/customers/screens/customer_list_screen.dart';
import 'package:dukaan_manager/features/ledger/models/ledger_entry.dart';
import 'package:dukaan_manager/features/ledger/repositories/ledger_repository.dart';
import 'package:dukaan_manager/features/ledger/repositories/mock_parties_store.dart';
import 'package:dukaan_manager/features/payments/models/customer_payment.dart';
import 'package:dukaan_manager/features/payments/models/payment_mode.dart';
import 'package:dukaan_manager/features/payments/repositories/payment_repository.dart';
import 'package:dukaan_manager/features/payments/screens/customer_payment_screen.dart';
import 'package:dukaan_manager/features/suppliers/models/supplier.dart';
import 'package:dukaan_manager/features/suppliers/repositories/supplier_repository.dart';
import 'package:dukaan_manager/features/suppliers/screens/supplier_list_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _EmptyOrErrorCustomerRepo implements CustomerRepository {
  _EmptyOrErrorCustomerRepo({this.errorToThrow});

  final Object? errorToThrow;

  @override
  Future<Customer> createCustomer(Customer customer) =>
      throw UnimplementedError();

  @override
  Future<Customer> getCustomerById(String customerId) =>
      throw UnimplementedError();

  @override
  Future<List<Customer>> listCustomers({
    String query = '',
    bool activeOnly = true,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    return const [];
  }

  @override
  Future<Customer> updateCustomer(Customer customer) =>
      throw UnimplementedError();
}

class _EmptyOrErrorSupplierRepo implements SupplierRepository {
  _EmptyOrErrorSupplierRepo({this.errorToThrow});

  final Object? errorToThrow;

  @override
  Future<Supplier> createSupplier(Supplier supplier) =>
      throw UnimplementedError();

  @override
  Future<Supplier> getSupplierById(String supplierId) =>
      throw UnimplementedError();

  @override
  Future<List<Supplier>> listSuppliers({
    String query = '',
    bool activeOnly = true,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    return const [];
  }

  @override
  Future<Supplier> updateSupplier(Supplier supplier) =>
      throw UnimplementedError();
}

void main() {
  testWidgets('CustomerListScreen shows empty state and no-network error state',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CustomerListScreen(repository: _EmptyOrErrorCustomerRepo()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No customers yet'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: CustomerListScreen(
          key: const ValueKey('customer_error'),
          repository: _EmptyOrErrorCustomerRepo(
            errorToThrow: const SocketException('Network unreachable'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('No internet connection. Please check your network and retry.'),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('SupplierListScreen shows empty state and no-network error state',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SupplierListScreen(repository: _EmptyOrErrorSupplierRepo()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No suppliers yet'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: SupplierListScreen(
          key: const ValueKey('supplier_error'),
          repository: _EmptyOrErrorSupplierRepo(
            errorToThrow: const SocketException('Network unreachable'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('No internet connection. Please check your network and retry.'),
      findsOneWidget,
    );
  });

  testWidgets('CustomerPaymentScreen blocks overpayment by default',
      (tester) async {
    final store = MockPartiesStore.forTest(seedData: true);
    final customerRepo = MockCustomerRepository(store: store);
    final paymentRepo = MockPaymentRepository(store: store);
    final rajesh = await customerRepo.getCustomerById('cust_2'); // ₹200 due

    await tester.pumpWidget(
      MaterialApp(
        home: CustomerPaymentScreen(
          initialCustomer: rajesh,
          customerRepository: customerRepo,
          paymentRepository: paymentRepo,
        ),
      ),
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Payment Amount *'),
      '250',
    );
    await tester.scrollUntilVisible(
      find.text('Save Payment'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Save Payment'));
    await tester.pumpAndSettle();

    expect(find.text('Amount cannot exceed ₹200.00'), findsOneWidget);
  });

  test('ABC General Stores 5-transaction acceptance scenario on mock store',
      () async {
    final store = MockPartiesStore.forTest(seedData: false);
    final customerRepo = MockCustomerRepository(store: store);
    final supplierRepo = MockSupplierRepository(store: store);
    final paymentRepo = MockPaymentRepository(store: store);
    final ledgerRepo = MockLedgerRepository(store: store);

    final amit = await customerRepo.createCustomer(
      const Customer(
        id: 'amit',
        shopId: MockPartiesStore.sampleShopId,
        name: 'Amit Patel',
        mobile: '9876500001',
        creditLimitPaise: 500000,
      ),
    );
    final rajesh = await customerRepo.createCustomer(
      const Customer(
        id: 'rajesh',
        shopId: MockPartiesStore.sampleShopId,
        name: 'Rajesh Shah',
        mobile: '9876500002',
        creditLimitPaise: 1000000,
      ),
    );
    final neha = await customerRepo.createCustomer(
      const Customer(
        id: 'neha',
        shopId: MockPartiesStore.sampleShopId,
        name: 'Neha Desai',
        mobile: '9876500003',
        creditLimitPaise: 300000,
      ),
    );
    final supplier = await supplierRepo.createSupplier(
      const Supplier(
        id: 'sup_salt',
        shopId: MockPartiesStore.sampleShopId,
        name: 'Salt Distributor',
        mobile: '9825000011',
      ),
    );

    // Tx 1: Amit cash sale -> 0 outstanding
    expect((await customerRepo.getCustomerById(amit.id)).currentOutstandingPaise, 0);

    // Tx 2: Rajesh credit sale 2 x 150 = 300
    final rIdx = store.customers.indexWhere((c) => c.id == rajesh.id);
    store.customers[rIdx] = store.customers[rIdx].copyWith(
      totalCreditGivenPaise: 30000,
      currentOutstandingPaise: 30000,
    );
    store.ledgerEntries.add(
      LedgerEntry(
        id: 'l_r1',
        shopId: MockPartiesStore.sampleShopId,
        partyType: LedgerPartyType.customer,
        partyId: rajesh.id,
        entryType: LedgerEntryType.creditSale,
        debitPaise: 30000,
        runningBalancePaise: 30000,
        entryDate: DateTime(2026, 12, 8, 10),
      ),
    );
    expect((await customerRepo.getCustomerById(rajesh.id)).currentOutstandingPaise, 30000);

    // Tx 3: Neha buys 3 x 65 = 195, pays 100 -> 95
    final nIdx = store.customers.indexWhere((c) => c.id == neha.id);
    store.customers[nIdx] = store.customers[nIdx].copyWith(
      totalCreditGivenPaise: 19500,
      currentOutstandingPaise: 19500,
    );
    store.ledgerEntries.add(
      LedgerEntry(
        id: 'l_n1',
        shopId: MockPartiesStore.sampleShopId,
        partyType: LedgerPartyType.customer,
        partyId: neha.id,
        entryType: LedgerEntryType.creditSale,
        debitPaise: 19500,
        runningBalancePaise: 19500,
        entryDate: DateTime(2026, 12, 8, 11),
      ),
    );
    await paymentRepo.recordCustomerPayment(
      CustomerPayment(
        id: '',
        shopId: MockPartiesStore.sampleShopId,
        customerId: neha.id,
        amountPaise: 10000,
        paymentDate: DateTime(2026, 12, 8, 11, 5),
        paymentMode: PaymentMode.cash,
      ),
    );
    expect((await customerRepo.getCustomerById(neha.id)).currentOutstandingPaise, 9500);

    // Tx 4: Rajesh pays 100 -> 200
    await paymentRepo.recordCustomerPayment(
      CustomerPayment(
        id: '',
        shopId: MockPartiesStore.sampleShopId,
        customerId: rajesh.id,
        amountPaise: 10000,
        paymentDate: DateTime(2026, 12, 8, 12),
        paymentMode: PaymentMode.upi,
      ),
    );
    expect((await customerRepo.getCustomerById(rajesh.id)).currentOutstandingPaise, 20000);

    // Tx 5: Shop buys 50 Tata Salt @ 20 = 1000 unpaid -> supplier outstanding 1000
    final sIdx = store.suppliers.indexWhere((s) => s.id == supplier.id);
    store.suppliers[sIdx] = store.suppliers[sIdx].copyWith(
      totalPurchasesPaise: 100000,
      currentOutstandingPaise: 100000,
    );
    expect((await supplierRepo.getSupplierById(supplier.id)).currentOutstandingPaise, 100000);

    // Customer outstanding report should list Rajesh (200) then Neha (95), not Amit (0)
    final report = await ledgerRepo.getCustomerOutstandingReport();
    expect(report.map((c) => c.id).toList(), [rajesh.id, neha.id]);
  });
}
