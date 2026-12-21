import 'package:dukaan_manager/features/ledger/models/ledger_entry.dart';
import 'package:dukaan_manager/features/ledger/repositories/ledger_repository.dart';
import 'package:dukaan_manager/features/ledger/repositories/mock_parties_store.dart';
import 'package:dukaan_manager/features/payments/models/payment_mode.dart';
import 'package:dukaan_manager/features/payments/models/supplier_payment.dart';
import 'package:dukaan_manager/features/payments/repositories/payment_repository.dart';
import 'package:dukaan_manager/features/suppliers/models/supplier.dart';
import 'package:dukaan_manager/features/suppliers/repositories/supplier_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('supplier balance calculations: 50 x 20 = 1000 unpaid, part paid, fully paid',
      () async {
    final store = MockPartiesStore.forTest(seedData: false);
    final supplierRepo = MockSupplierRepository(store: store);
    final paymentRepo = MockPaymentRepository(store: store);
    final ledgerRepo = MockLedgerRepository(store: store);

    final supplier = await supplierRepo.createSupplier(
      const Supplier(
        id: 'sup_salt',
        shopId: MockPartiesStore.sampleShopId,
        name: 'Shree Wholesale Traders',
        mobile: '9825000011',
        openingBalancePaise: 0,
      ),
    );

    // Purchase: 50 Tata Salt @ ₹20 = ₹1,000 (100000 paise), unpaid.
    final idx = store.suppliers.indexWhere((s) => s.id == supplier.id);
    store.suppliers[idx] = store.suppliers[idx].copyWith(
      totalPurchasesPaise: 100000,
      currentOutstandingPaise: 100000,
    );
    store.ledgerEntries.add(
      LedgerEntry(
        id: 'led_pur_1',
        shopId: MockPartiesStore.sampleShopId,
        partyType: LedgerPartyType.supplier,
        partyId: supplier.id,
        entryType: LedgerEntryType.purchase,
        referenceNumber: 'PUR-1001',
        debitPaise: 100000,
        creditPaise: 0,
        runningBalancePaise: 100000,
        entryDate: DateTime(2026, 12, 8, 9, 0),
        description: 'Tata Salt 1kg x 50 @ ₹20',
      ),
    );

    final afterPurchase = await supplierRepo.getSupplierById(supplier.id);
    expect(afterPurchase.currentOutstandingPaise, 100000);

    // Part payment: ₹400 (40000 paise) -> outstanding ₹600 (60000 paise).
    await paymentRepo.recordSupplierPayment(
      SupplierPayment(
        id: '',
        shopId: MockPartiesStore.sampleShopId,
        supplierId: supplier.id,
        amountPaise: 40000,
        paymentDate: DateTime(2026, 12, 8, 14, 0),
        paymentMode: PaymentMode.bankTransfer,
        transactionReference: 'NEFT-001',
      ),
    );

    final afterPartPay = await supplierRepo.getSupplierById(supplier.id);
    expect(afterPartPay.totalPaymentsMadePaise, 40000);
    expect(afterPartPay.currentOutstandingPaise, 60000);

    // Final payment: ₹600 (60000 paise) -> outstanding ₹0.
    await paymentRepo.recordSupplierPayment(
      SupplierPayment(
        id: '',
        shopId: MockPartiesStore.sampleShopId,
        supplierId: supplier.id,
        amountPaise: 60000,
        paymentDate: DateTime(2026, 12, 9, 10, 0),
        paymentMode: PaymentMode.upi,
        transactionReference: 'UPI-002',
      ),
    );

    final afterFullPay = await supplierRepo.getSupplierById(supplier.id);
    expect(afterFullPay.totalPaymentsMadePaise, 100000);
    expect(afterFullPay.currentOutstandingPaise, 0);

    final ledger = await ledgerRepo.getSupplierLedger(supplier.id);
    expect(ledger.length, 3);
    expect(ledger[0].runningBalancePaise, 100000);
    expect(ledger[1].runningBalancePaise, 60000);
    expect(ledger[2].runningBalancePaise, 0);
  });
}
