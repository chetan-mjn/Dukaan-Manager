import 'package:dukaan_manager/core/design/app_theme.dart';
import 'package:dukaan_manager/features/catalogue/data/catalogue_repository.dart';
import 'package:dukaan_manager/features/transactions/data/transaction_models.dart';
import 'package:dukaan_manager/features/transactions/data/transaction_repository.dart';
import 'package:dukaan_manager/features/transactions/presentation/transactions_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/test_http_client_adapter.dart';

void main() {
  testWidgets('sale form previews line amount and saves server response', (
    tester,
  ) async {
    Map<String, dynamic>? savedSale;
    Map<String, dynamic>? submitted;
    Map<String, dynamic>? headerPatch;
    final client = testDio(
      TestHttpClientAdapter((options) {
        if (options.path == '/api/v1/products') {
          return {
            'items': [
              {
                'id': 7,
                'shop_id': 2,
                'category_id': null,
                'name': 'Tea',
                'barcode': null,
                'selling_price': '10.00',
                'purchase_price': null,
                'unit': 'piece',
                'is_active': true,
                'created_at': '2026-01-01T10:00:00Z',
                'updated_at': '2026-01-01T10:00:00Z',
              },
            ],
            'total': 1,
            'offset': 0,
            'limit': 100,
          };
        }
        if (options.path == '/api/v1/stock') {
          return {
            'items': [
              {
                'product_id': 7,
                'product_name': 'Tea',
                'category_id': null,
                'category_name': null,
                'barcode': null,
                'unit': 'piece',
                'is_active': true,
                'selling_price': '10.0000',
                'purchase_price': null,
                'total_purchase_qty': 8,
                'total_sale_qty': 3,
                'balance_stock': 5,
              },
            ],
            'total': 1,
            'offset': 0,
            'limit': 100,
          };
        }
        if (options.path == '/api/v1/sales' && options.method == 'POST') {
          submitted = Map<String, dynamic>.from(options.data as Map);
          final lines = submitted!['lines'] as List;
          savedSale = {
            'id': 11,
            'shop_id': 2,
            'customer': submitted!['customer'],
            'sale_date': submitted!['sale_date'],
            'total': '12.0000',
            'children': [
              {
                'id': 21,
                'product_id': 7,
                'product_name': 'Tea',
                'sale_qty': lines[0]['sale_qty'],
                'sale_rate': lines[0]['sale_rate'],
                'sale_amt': '12.0000',
              },
            ],
          };
          return savedSale!;
        }
        if (options.path == '/api/v1/sales/11' && options.method == 'PATCH') {
          headerPatch = Map<String, dynamic>.from(options.data as Map);
          savedSale = {
            ...savedSale!,
            'customer': headerPatch!['customer'],
            'sale_date': headerPatch!['sale_date'],
          };
          return savedSale!;
        }
        if (options.path == '/api/v1/sales/11/cancel' &&
            options.method == 'POST') {
          final payload = Map<String, dynamic>.from(options.data as Map);
          savedSale = {
            ...savedSale!,
            'cancelled_at': '2026-12-18T12:00:00',
            'cancellation_reason': payload['reason'],
          };
          return savedSale!;
        }
        if (options.path == '/api/v1/sales') {
          return {
            'items': savedSale == null ? [] : [savedSale],
            'total': savedSale == null ? 0 : 1,
            'offset': 0,
            'limit': 100,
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
          home: const TransactionsScreen(kind: TransactionKind.sale),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No sales yet.'), findsOneWidget);
    await tester.tap(find.text('New sale'));
    await tester.pumpAndSettle();
    expect(find.text('Scan barcode'), findsOneWidget);
    await tester.tap(find.text('Add product line'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('No product selected'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tea · Stock: 5').last);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(1), '3');
    await tester.enterText(find.byType(TextFormField).at(2), '4');
    await tester.pumpAndSettle();
    expect(find.text('Amount: 12'), findsOneWidget);
    expect(find.text('Total: 12'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(submitted?['customer'], isNull);
    expect(submitted?['lines'], [
      {'product_id': 7, 'sale_qty': 3, 'sale_rate': 4},
    ]);
    expect(find.textContaining('Total: 12.0000'), findsOneWidget);
    await tester.tap(find.text('Sale #11'));
    await tester.pumpAndSettle();
    expect(find.text('Tea'), findsOneWidget);
    expect(
      find.textContaining('Quantity: 3 · Rate: 4 · Amount: 12.0000'),
      findsOneWidget,
    );
    await tester.tap(find.text('Edit details'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Corner Shop');
    await tester.tap(find.widgetWithText(FilledButton, 'Save').last);
    await tester.pumpAndSettle();
    expect(headerPatch?['customer'], 'Corner Shop');
    expect(headerPatch?['sale_date'], isA<String>());
    expect(find.text('Corner Shop'), findsOneWidget);
    await tester.tap(find.text('Void'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Returned items');
    await tester.tap(find.widgetWithText(FilledButton, 'Void').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Voided'), findsOneWidget);
    expect(find.text('Edit details'), findsNothing);
  });
}
