import 'package:dukaan_manager/features/customers/models/customer.dart';
import 'package:dukaan_manager/features/customers/repositories/customer_repository.dart';
import 'package:dukaan_manager/features/ledger/models/ledger_entry.dart';
import 'package:dukaan_manager/features/ledger/repositories/ledger_repository.dart';
import 'package:dukaan_manager/features/ledger/repositories/mock_parties_store.dart';
import 'package:dukaan_manager/features/payments/models/customer_payment.dart';
import 'package:dukaan_manager/features/payments/models/payment_mode.dart';
import 'package:dukaan_manager/features/payments/repositories/payment_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sample data balances: Rajesh 300 -> 200, Neha 95, Amit 0', () async {
    final store = MockPartiesStore.forTest(seedData: false);
    final customerRepo = MockCustomerRepository(store: store);
    final paymentRepo = MockPaymentRepository(store: store);
    final ledgerRepo = MockLedgerRepository(store: store);

    final amit = await customerRepo.createCustomer(
      const Customer(
        id: 'cust_amit',
        shopId: MockPartiesStore.sampleShopId,
        name: 'Amit Patel',
        mobile: '9876500001',
        creditLimitPaise: 500000,
        openingBalancePaise: 0,
      ),
    );
    final rajesh = await customerRepo.createCustomer(
      const Customer(
        id: 'cust_rajesh',
        shopId: MockPartiesStore.sampleShopId,
        name: 'Rajesh Shah',
        mobile: '9876500002',
        creditLimitPaise: 1000000,
        openingBalancePaise: 0,
      ),
    );
    final neha = await customerRepo.createCustomer(
      const Customer(
        id: 'cust_neha',
        shopId: MockPartiesStore.sampleShopId,
        name: 'Neha Desai',
        mobile: '9876500003',
        creditLimitPaise: 300000,
        openingBalancePaise: 0,
      ),
    );

    // (1) Amit buys 2 Tata Salt @ 25 = 50, pays cash -> 0 credit outstanding.
    expect((await customerRepo.getCustomerById(amit.id)).currentOutstandingPaise, 0);

    // (2) Rajesh buys 2L Fortune Oil @ 150 = 300 on credit -> 30000 paise.
    final rajeshIdx = store.customers.indexWhere((c) => c.id == rajesh.id);
    store.customers[rajeshIdx] = store.customers[rajeshIdx].copyWith(
      totalCreditGivenPaise: 30000,
      currentOutstandingPaise: 30000,
    );
    store.ledgerEntries.add(
      LedgerEntry(
        id: 'led_rajesh_sale',
        shopId: MockPartiesStore.sampleShopId,
        partyType: LedgerPartyType.customer,
        partyId: rajesh.id,
        entryType: LedgerEntryType.creditSale,
        debitPaise: 30000,
        creditPaise: 0,
        runningBalancePaise: 30000,
        entryDate: DateTime(2026, 12, 8, 10, 0),
        description: 'Fortune Oil 1L x 2',
      ),
    );
    expect(
      (await customerRepo.getCustomerById(rajesh.id)).currentOutstandingPaise,
      30000,
    );

    // (3) Neha buys 3 Colgate @ 65 = 195, pays 100 immediately -> 9500 paise.
    final nehaIdx = store.customers.indexWhere((c) => c.id == neha.id);
    store.customers[nehaIdx] = store.customers[nehaIdx].copyWith(
      totalCreditGivenPaise: 19500,
      currentOutstandingPaise: 19500,
    );
    store.ledgerEntries.add(
      LedgerEntry(
        id: 'led_neha_sale',
        shopId: MockPartiesStore.sampleShopId,
        partyType: LedgerPartyType.customer,
        partyId: neha.id,
        entryType: LedgerEntryType.creditSale,
        debitPaise: 19500,
        creditPaise: 0,
        runningBalancePaise: 19500,
        entryDate: DateTime(2026, 12, 8, 11, 0),
        description: 'Colgate 100g x 3',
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
    expect(
      (await customerRepo.getCustomerById(neha.id)).currentOutstandingPaise,
      9500,
    );

    // (4) Rajesh pays 100 toward outstanding -> 20000 paise.
    await paymentRepo.recordCustomerPayment(
      CustomerPayment(
        id: '',
        shopId: MockPartiesStore.sampleShopId,
        customerId: rajesh.id,
        amountPaise: 10000,
        paymentDate: DateTime(2026, 12, 8, 12, 0),
        paymentMode: PaymentMode.upi,
      ),
    );
    expect(
      (await customerRepo.getCustomerById(rajesh.id)).currentOutstandingPaise,
      20000,
    );

    final rajeshLedger = await ledgerRepo.getCustomerLedger(rajesh.id);
    expect(rajeshLedger.length, 2);
    expect(rajeshLedger[0].runningBalancePaise, 30000);
    expect(rajeshLedger[1].runningBalancePaise, 20000);
  });
}
