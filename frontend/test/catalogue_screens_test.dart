import 'package:dukaan_manager/core/design/app_theme.dart';
import 'package:dukaan_manager/features/catalogue/data/catalogue_repository.dart';
import 'package:dukaan_manager/features/catalogue/presentation/categories_screen.dart';
import 'package:dukaan_manager/features/catalogue/presentation/products_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/test_http_client_adapter.dart';

void main() {
  testWidgets('categories screen displays records returned by the API', (
    tester,
  ) async {
    final client = testDio(
      TestHttpClientAdapter(
        (options) => [
          {
            'id': 1,
            'shop_id': 2,
            'name': 'Beverages',
            'created_at': '2026-01-01T10:00:00Z',
          },
        ],
      ),
    );
    addTearDown(client.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogueRepositoryProvider.overrideWithValue(
            CatalogueRepository(client),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const CategoriesScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Beverages'), findsOneWidget);
    expect(
      find.text('No categories yet. Add one to organize your products.'),
      findsNothing,
    );
    expect(
      tester.getSemantics(find.text('Categories')),
      matchesSemantics(label: 'Categories', isHeader: true),
    );
  });

  testWidgets('products screen displays real response fields and price text', (
    tester,
  ) async {
    final client = testDio(
      TestHttpClientAdapter((options) {
        if (options.path == '/api/v1/categories') return [];
        return {
          'items': [
            {
              'id': 4,
              'shop_id': 2,
              'category_id': null,
              'name': 'Tea',
              'barcode': 'ABC123',
              'selling_price': '12.30',
              'purchase_price': '8.10',
              'unit': 'packet',
              'is_active': true,
              'created_at': '2026-01-01T10:00:00Z',
              'updated_at': '2026-01-01T10:00:00Z',
            },
          ],
          'total': 1,
          'offset': 0,
          'limit': 50,
        };
      }),
    );
    addTearDown(client.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogueRepositoryProvider.overrideWithValue(
            CatalogueRepository(client),
          ),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const ProductsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tea'), findsOneWidget);
    expect(find.textContaining('ABC123'), findsOneWidget);
    expect(find.textContaining('Selling price: 12.30'), findsOneWidget);
    expect(
      tester.getSemantics(find.text('Products')),
      matchesSemantics(label: 'Products', isHeader: true),
    );
    expect(find.byTooltip('Scan barcode'), findsOneWidget);

    await tester.tap(find.text('Add product'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Scan barcode'), findsNWidgets(2));
  });
}
