import 'package:dukaan_manager/core/design/app_theme.dart';
import 'package:dukaan_manager/features/catalogue/data/catalogue_repository.dart';
import 'package:dukaan_manager/features/inventory/presentation/inventory_screen.dart';
import 'package:dukaan_manager/features/transactions/data/transaction_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/test_http_client_adapter.dart';

void main() {
  testWidgets('inventory displays stock details and sends search filters', (
    tester,
  ) async {
    String? requestedSearch;
    final client = testDio(
      TestHttpClientAdapter((options) {
        if (options.path == '/api/v1/categories') {
          return [
            {
              'id': 3,
              'shop_id': 2,
              'name': 'Grocery',
              'created_at': '2026-01-01T10:00:00Z',
            },
          ];
        }
        if (options.path == '/api/v1/stock') {
          requestedSearch = options.queryParameters['search'] as String?;
          return {
            'items': [
              {
                'product_id': 7,
                'product_name': 'Tea',
                'category_id': 3,
                'category_name': 'Grocery',
                'barcode': '890123',
                'unit': 'piece',
                'is_active': true,
                'selling_price': '10.0000',
                'purchase_price': '8.0000',
                'total_purchase_qty': 8,
                'total_sale_qty': 3,
                'balance_stock': 5,
              },
            ],
            'total': 1,
            'offset': 0,
            'limit': 50,
          };
        }
        throw StateError(
          'Unexpected request: ${options.method} ${options.path}',
        );
      }),
    );
    addTearDown(client.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogueRepositoryProvider.overrideWithValue(
            CatalogueRepository(client),
          ),
          transactionRepositoryProvider.overrideWithValue(
            TransactionRepository(client),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const InventoryScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Inventory'), findsOneWidget);
    expect(find.text('Tea'), findsOneWidget);
    expect(find.textContaining('Purchased: 8'), findsOneWidget);
    expect(find.textContaining('Sold: 3'), findsOneWidget);
    expect(find.text('5 piece'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'tea');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(requestedSearch, 'tea');
  });
}
