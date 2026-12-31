import 'package:dio/dio.dart';
import 'package:dukaan_manager/features/catalogue/data/catalogue_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_http_client_adapter.dart';

void main() {
  test(
    'category list uses the authenticated categories collection route',
    () async {
      late RequestOptions request;
      final repository = CatalogueRepository(
        testDio(
          TestHttpClientAdapter((options) {
            request = options;
            return [
              {
                'id': 7,
                'shop_id': 3,
                'name': 'Beverages',
                'created_at': '2026-01-01T10:00:00Z',
              },
            ];
          }),
        ),
      );

      final categories = await repository.listCategories();

      expect(request.method, 'GET');
      expect(request.path, '/api/v1/categories');
      expect(request.queryParameters, {'offset': 0, 'limit': 100});
      expect(categories.single.name, 'Beverages');
    },
  );

  test(
    'product queries pass supported search, category and paging filters',
    () async {
      late RequestOptions request;
      final repository = CatalogueRepository(
        testDio(
          TestHttpClientAdapter((options) {
            request = options;
            return {'items': [], 'total': 0, 'offset': 50, 'limit': 25};
          }),
        ),
      );

      final page = await repository.listProducts(
        offset: 50,
        limit: 25,
        search: ' tea ',
        categoryId: 7,
        isActive: false,
      );

      expect(request.method, 'GET');
      expect(request.path, '/api/v1/products');
      expect(request.queryParameters, {
        'offset': 50,
        'limit': 25,
        'is_active': false,
        'search': 'tea',
        'category_id': 7,
      });
      expect(page.total, 0);
    },
  );

  test(
    'product create sends exact decimal strings and never sends shop_id',
    () async {
      late RequestOptions request;
      final repository = CatalogueRepository(
        testDio(
          TestHttpClientAdapter((options) {
            request = options;
            return {
              'id': 9,
              'shop_id': 3,
              'category_id': null,
              'name': 'Tea',
              'barcode': null,
              'selling_price': '12.30',
              'purchase_price': '8.10',
              'unit': 'packet',
              'is_active': true,
              'created_at': '2026-01-01T10:00:00Z',
              'updated_at': '2026-01-01T10:00:00Z',
            };
          }),
        ),
      );

      final product = await repository.createProduct({
        'name': 'Tea',
        'category_id': null,
        'barcode': null,
        'selling_price': '12.30',
        'purchase_price': '8.10',
        'unit': 'packet',
      });

      expect(request.method, 'POST');
      expect(request.path, '/api/v1/products');
      expect(request.data, {
        'name': 'Tea',
        'category_id': null,
        'barcode': null,
        'selling_price': '12.30',
        'purchase_price': '8.10',
        'unit': 'packet',
      });
      expect(request.data, isNot(contains('shop_id')));
      expect(product.sellingPrice, '12.30');
      expect(product.purchasePrice, '8.10');
    },
  );

  test('barcode lookup uses the backend barcode endpoint', () async {
    late RequestOptions request;
    final repository = CatalogueRepository(
      testDio(
        TestHttpClientAdapter((options) {
          request = options;
          return {
            'id': 9,
            'shop_id': 3,
            'category_id': null,
            'name': 'Tea',
            'barcode': 'ABC123',
            'selling_price': '12.30',
            'purchase_price': null,
            'unit': 'packet',
            'is_active': true,
            'created_at': '2026-01-01T10:00:00Z',
            'updated_at': '2026-01-01T10:00:00Z',
          };
        }),
      ),
    );

    final product = await repository.getProductByBarcode('ABC123');

    expect(request.method, 'GET');
    expect(request.path, '/api/v1/products/barcode/ABC123');
    expect(product.barcode, 'ABC123');
  });

  test('barcode lookup can include inactive shop products', () async {
    late RequestOptions request;
    final repository = CatalogueRepository(
      testDio(
        TestHttpClientAdapter((options) {
          request = options;
          return {
            'id': 9,
            'shop_id': 3,
            'category_id': null,
            'name': 'Tea',
            'barcode': 'ABC123',
            'selling_price': '12.30',
            'purchase_price': null,
            'unit': 'packet',
            'is_active': false,
            'created_at': '2026-01-01T10:00:00Z',
            'updated_at': '2026-01-01T10:00:00Z',
          };
        }),
      ),
    );

    final product = await repository.getProductByBarcode(
      'ABC123',
      includeInactive: true,
    );

    expect(request.queryParameters, {'include_inactive': true});
    expect(product.isActive, isFalse);
  });
}
