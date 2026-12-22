import 'package:flutter_test/flutter_test.dart';

import 'package:frontend/models/sale.dart';
import 'package:frontend/models/sale_item.dart';
import 'package:frontend/services/sales_repository.dart';

Sale _makeSale({
  required String id,
  required DateTime date,
  required List<SaleItem> items,
  double discount = 0,
}) {
  return Sale(saleId: id, saleDate: date, items: items, discount: discount);
}

void main() {
  group('SalesRepository Tests', () {
    test('starts empty and exposes an unmodifiable list', () {
      final repo = SalesRepository();

      expect(repo.sales, isEmpty);
      expect(
        () => repo.sales.add(
          _makeSale(id: 'INV-1', date: DateTime(2026, 12, 21), items: []),
        ),
        throwsUnsupportedError,
      );
    });

    test('adds sales and notifies listeners', () {
      final repo = SalesRepository();
      var notifyCount = 0;
      repo.addListener(() => notifyCount++);

      final sale = _makeSale(
        id: 'INV-100',
        date: DateTime(2026, 12, 21, 10, 30),
        items: [
          SaleItem(
            productId: 'P1',
            productName: 'Rice',
            quantity: 2,
            unitPrice: 60,
          ),
        ],
      );

      repo.addSale(sale);

      expect(notifyCount, 1);
      expect(repo.sales.length, 1);
      expect(repo.sales.first.saleId, 'INV-100');
    });

    test('filters date ranges inclusively and sorts newest first', () {
      final repo = SalesRepository();
      final earlyMorning = _makeSale(
        id: 'INV-EARLY',
        date: DateTime(2026, 12, 20, 0, 0),
        items: [
          SaleItem(
            productId: 'P1',
            productName: 'Rice',
            quantity: 1,
            unitPrice: 50,
          ),
        ],
      );
      final lateNight = _makeSale(
        id: 'INV-LATE',
        date: DateTime(2026, 12, 21, 23, 59, 59),
        items: [
          SaleItem(
            productId: 'P2',
            productName: 'Sugar',
            quantity: 1,
            unitPrice: 40,
          ),
        ],
      );
      final outsideBefore = _makeSale(
        id: 'INV-BEFORE',
        date: DateTime(2026, 12, 19, 23, 59, 59),
        items: [],
      );
      final outsideAfter = _makeSale(
        id: 'INV-AFTER',
        date: DateTime(2026, 12, 22, 0, 0, 0),
        items: [],
      );

      repo.addSale(outsideBefore);
      repo.addSale(earlyMorning);
      repo.addSale(outsideAfter);
      repo.addSale(lateNight);

      final result = repo.getSalesForDateRange(
        DateTime(2026, 12, 20),
        DateTime(2026, 12, 21),
      );

      expect(result.map((s) => s.saleId).toList(), ['INV-LATE', 'INV-EARLY']);
    });

    test('calculates totals, discounts, counts, and items with rounding', () {
      final repo = SalesRepository();
      final sale1 = _makeSale(
        id: 'INV-1',
        date: DateTime(2026, 12, 21, 9, 0),
        discount: 10.05,
        items: [
          SaleItem(
            productId: 'P1',
            productName: 'Item A',
            quantity: 2,
            unitPrice: 33.33,
          ),
          SaleItem(
            productId: 'P2',
            productName: 'Item B',
            quantity: 1,
            unitPrice: 0.1,
          ),
        ],
      );
      final sale2 = _makeSale(
        id: 'INV-2',
        date: DateTime(2026, 12, 21, 14, 0),
        discount: 0,
        items: [
          SaleItem(
            productId: 'P3',
            productName: 'Item C',
            quantity: 3,
            unitPrice: 0.2,
          ),
        ],
      );

      repo.addSale(sale1);
      repo.addSale(sale2);

      // sale1: (66.66 + 0.10) - 10.05 = 56.71
      // sale2: 0.60
      // total: 57.31
      expect(repo.getTotalSales(repo.sales), 57.31);
      expect(repo.getTotalDiscounts(repo.sales), 10.05);
      expect(repo.getTransactionCount(repo.sales), 2);
      expect(repo.getTotalItemsSold(repo.sales), 6);
    });
  });
}
