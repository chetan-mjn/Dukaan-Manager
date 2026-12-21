import '../../customers/models/customer.dart';
import '../../payments/models/customer_payment.dart';
import '../../payments/models/payment_mode.dart';
import '../../payments/models/supplier_payment.dart';
import '../../suppliers/models/supplier.dart';
import '../models/ledger_entry.dart';

/// Shared in-memory mock data store for Intern 4's module.
/// TEMPORARY: Used only when [DukaanPartiesConfig.useMockData] is `true`.
class MockPartiesStore {
  MockPartiesStore._({bool seedData = true}) {
    if (seedData) {
      _seed();
    }
  }

  /// Creates an isolated store instance for unit tests.
  factory MockPartiesStore.forTest({bool seedData = false}) {
    return MockPartiesStore._(seedData: seedData);
  }

  static final MockPartiesStore instance = MockPartiesStore._();

  static const String sampleShopId = 'shop_abc_001';

  final List<Customer> customers = [];
  final List<Supplier> suppliers = [];
  final List<CustomerPayment> customerPayments = [];
  final List<SupplierPayment> supplierPayments = [];
  final List<LedgerEntry> ledgerEntries = [];

  int _idCounter = 100;

  String nextId(String prefix) {
    _idCounter += 1;
    return '${prefix}_$_idCounter';
  }

  void _seed() {
    final now = DateTime(2026, 12, 8, 10, 0);

    customers.addAll([
      Customer(
        id: 'cust_1',
        shopId: sampleShopId,
        name: 'Amit Patel',
        mobile: '9876500001',
        address: 'Station Road, Shop Area',
        customerType: CustomerType.retail,
        creditLimitPaise: 500000,
        openingBalancePaise: 0,
        totalCreditGivenPaise: 0,
        totalPaymentsReceivedPaise: 0,
        currentOutstandingPaise: 0,
        overdueAmountPaise: 0,
        lastTransactionDate: now.subtract(const Duration(days: 2)),
        remarks: 'Regular cash customer',
      ),
      Customer(
        id: 'cust_2',
        shopId: sampleShopId,
        name: 'Rajesh Shah',
        mobile: '9876500002',
        address: 'MG Road, Sector 4',
        customerType: CustomerType.retail,
        creditLimitPaise: 1000000,
        openingBalancePaise: 0,
        totalCreditGivenPaise: 30000,
        totalPaymentsReceivedPaise: 10000,
        currentOutstandingPaise: 20000,
        overdueAmountPaise: 0,
        lastTransactionDate: now.subtract(const Duration(days: 1)),
        remarks: 'Monthly udhar account',
      ),
      Customer(
        id: 'cust_3',
        shopId: sampleShopId,
        name: 'Neha Desai',
        mobile: '9876500003',
        address: 'Market Yard',
        customerType: CustomerType.wholesale,
        creditLimitPaise: 300000,
        openingBalancePaise: 0,
        totalCreditGivenPaise: 19500,
        totalPaymentsReceivedPaise: 10000,
        currentOutstandingPaise: 9500,
        overdueAmountPaise: 0,
        lastTransactionDate: now,
        remarks: 'Partial payment buyer',
      ),
    ]);

    suppliers.addAll([
      Supplier(
        id: 'sup_1',
        shopId: sampleShopId,
        name: 'Shree Wholesale Traders',
        contactPerson: 'Mahesh Gupta',
        mobile: '9825000011',
        address: 'APMC Yard, Block B',
        openingBalancePaise: 0,
        totalPurchasesPaise: 100000,
        totalPaymentsMadePaise: 40000,
        currentOutstandingPaise: 60000,
        lastTransactionDate: now.subtract(const Duration(days: 3)),
        remarks: 'Salt and staples distributor',
      ),
      Supplier(
        id: 'sup_2',
        shopId: sampleShopId,
        name: 'Metro FMCG Distributors',
        contactPerson: 'Kiran Joshi',
        mobile: '9825000022',
        address: 'Ring Road Godown 12',
        openingBalancePaise: 0,
        totalPurchasesPaise: 250000,
        totalPaymentsMadePaise: 250000,
        currentOutstandingPaise: 0,
        lastTransactionDate: now.subtract(const Duration(days: 5)),
        remarks: 'Oil and personal care',
      ),
    ]);

    customerPayments.addAll([
      CustomerPayment(
        id: 'cpay_1',
        shopId: sampleShopId,
        customerId: 'cust_2',
        customerName: 'Rajesh Shah',
        amountPaise: 10000,
        paymentDate: now.subtract(const Duration(days: 1)),
        paymentMode: PaymentMode.cash,
        remarks: 'Partial payment toward oil bill',
      ),
      CustomerPayment(
        id: 'cpay_2',
        shopId: sampleShopId,
        customerId: 'cust_3',
        customerName: 'Neha Desai',
        amountPaise: 10000,
        paymentDate: now,
        paymentMode: PaymentMode.upi,
        transactionReference: 'UPI-40918273',
        remarks: 'Paid at counter during purchase',
      ),
    ]);

    supplierPayments.add(
      SupplierPayment(
        id: 'spay_1',
        shopId: sampleShopId,
        supplierId: 'sup_1',
        supplierName: 'Shree Wholesale Traders',
        amountPaise: 40000,
        paymentDate: now.subtract(const Duration(days: 2)),
        paymentMode: PaymentMode.bankTransfer,
        transactionReference: 'NEFT-778812',
        remarks: 'Part payment for Tata Salt stock',
      ),
    );

    ledgerEntries.addAll([
      LedgerEntry(
        id: 'led_1',
        shopId: sampleShopId,
        partyType: LedgerPartyType.customer,
        partyId: 'cust_2',
        entryType: LedgerEntryType.creditSale,
        referenceNumber: 'INV-1002',
        debitPaise: 30000,
        creditPaise: 0,
        runningBalancePaise: 30000,
        entryDate: now.subtract(const Duration(days: 2)),
        description: 'Fortune Oil 1L x 2 (credit)',
      ),
      LedgerEntry(
        id: 'led_2',
        shopId: sampleShopId,
        partyType: LedgerPartyType.customer,
        partyId: 'cust_2',
        entryType: LedgerEntryType.customerPayment,
        referenceId: 'cpay_1',
        debitPaise: 0,
        creditPaise: 10000,
        runningBalancePaise: 20000,
        entryDate: now.subtract(const Duration(days: 1)),
        paymentMode: PaymentMode.cash,
        description: 'Cash payment received',
      ),
      LedgerEntry(
        id: 'led_3',
        shopId: sampleShopId,
        partyType: LedgerPartyType.customer,
        partyId: 'cust_3',
        entryType: LedgerEntryType.creditSale,
        referenceNumber: 'INV-1003',
        debitPaise: 19500,
        creditPaise: 0,
        runningBalancePaise: 19500,
        entryDate: now,
        description: 'Colgate 100g x 3',
      ),
      LedgerEntry(
        id: 'led_4',
        shopId: sampleShopId,
        partyType: LedgerPartyType.customer,
        partyId: 'cust_3',
        entryType: LedgerEntryType.customerPayment,
        referenceId: 'cpay_2',
        debitPaise: 0,
        creditPaise: 10000,
        runningBalancePaise: 9500,
        entryDate: now,
        paymentMode: PaymentMode.upi,
        description: 'UPI payment received',
      ),
      LedgerEntry(
        id: 'led_5',
        shopId: sampleShopId,
        partyType: LedgerPartyType.supplier,
        partyId: 'sup_1',
        entryType: LedgerEntryType.purchase,
        referenceNumber: 'PUR-2001',
        debitPaise: 100000,
        creditPaise: 0,
        runningBalancePaise: 100000,
        entryDate: now.subtract(const Duration(days: 3)),
        description: 'Tata Salt 1kg x 50',
      ),
      LedgerEntry(
        id: 'led_6',
        shopId: sampleShopId,
        partyType: LedgerPartyType.supplier,
        partyId: 'sup_1',
        entryType: LedgerEntryType.supplierPayment,
        referenceId: 'spay_1',
        debitPaise: 0,
        creditPaise: 40000,
        runningBalancePaise: 60000,
        entryDate: now.subtract(const Duration(days: 2)),
        paymentMode: PaymentMode.bankTransfer,
        description: 'Bank transfer to supplier',
      ),
    ]);
  }
}
