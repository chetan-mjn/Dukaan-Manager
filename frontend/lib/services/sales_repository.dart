import 'package:material_ui/material_ui.dart';

import '../models/sale.dart';

class SalesRepository extends ChangeNotifier {
  final List<Sale> _sales = [];

  List<Sale> get sales => List.unmodifiable(_sales);

  static double roundCurrency(double amount) {
    return (amount * 100).roundToDouble() / 100;
  }

  void addSale(Sale sale) {
    _sales.add(sale);
    notifyListeners();
  }

  List<Sale> getSalesForDateRange(DateTime start, DateTime end) {
    final startDate = DateTime(start.year, start.month, start.day);
    final endDateExclusive = DateTime(end.year, end.month, end.day + 1);

    final filtered = _sales.where((sale) {
      return !sale.saleDate.isBefore(startDate) &&
          sale.saleDate.isBefore(endDateExclusive);
    }).toList();

    filtered.sort((a, b) => b.saleDate.compareTo(a.saleDate));
    return filtered;
  }

  double getTotalSales(List<Sale> transactions) {
    final total = transactions.fold<double>(
      0,
      (sum, sale) => sum + sale.totalAmount,
    );
    return roundCurrency(total);
  }

  double getTotalDiscounts(List<Sale> transactions) {
    final total = transactions.fold<double>(
      0,
      (sum, sale) => sum + sale.discount,
    );
    return roundCurrency(total);
  }

  int getTransactionCount(List<Sale> transactions) {
    return transactions.length;
  }

  int getTotalItemsSold(List<Sale> transactions) {
    return transactions.fold(
      0,
      (sum, sale) =>
          sum +
          sale.items.fold(
            0,
            (itemSum, item) => itemSum + item.quantity.toInt(),
          ),
    );
  }
}
