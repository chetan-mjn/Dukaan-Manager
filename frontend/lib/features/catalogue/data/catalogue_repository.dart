import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import 'catalogue_models.dart';

final catalogueRepositoryProvider = Provider<CatalogueRepository>(
  (ref) => CatalogueRepository(ref.watch(apiClientProvider)),
);

class CatalogueRepository {
  const CatalogueRepository(this._client);

  final Dio _client;

  Future<List<Category>> listCategories() async {
    final response = await _request(
      () => _client.get(
        '/api/v1/categories',
        queryParameters: const {'offset': 0, 'limit': 100},
      ),
    );
    if (response.data is! List) {
      throw const FormatException('Expected category list from server');
    }
    return (response.data as List)
        .map((item) => Category.fromJson(_object(item)))
        .toList(growable: false);
  }

  Future<Category> createCategory(String name) async {
    final response = await _request(
      () => _client.post('/api/v1/categories', data: {'name': name.trim()}),
    );
    return Category.fromJson(_object(response.data));
  }

  Future<Category> updateCategory(int id, String name) async {
    final response = await _request(
      () =>
          _client.patch('/api/v1/categories/$id', data: {'name': name.trim()}),
    );
    return Category.fromJson(_object(response.data));
  }

  Future<void> deleteCategory(int id) async {
    await _request(() => _client.delete('/api/v1/categories/$id'));
  }

  Future<ProductPage> listProducts({
    int offset = 0,
    int limit = 50,
    String? search,
    int? categoryId,
    bool isActive = true,
  }) async {
    final response = await _request(
      () => _client.get(
        '/api/v1/products',
        queryParameters: {
          'offset': offset,
          'limit': limit,
          'is_active': isActive,
          if (search != null && search.trim().isNotEmpty) ...{
            'search': search.trim(),
          },
          if (categoryId != null) ...{'category_id': categoryId},
        },
      ),
    );
    return ProductPage.fromJson(_object(response.data));
  }

  Future<Product> getProductByBarcode(
    String barcode, {
    bool includeInactive = false,
  }) async {
    final response = await _request(
      () => _client.get(
        '/api/v1/products/barcode/${Uri.encodeComponent(barcode.trim())}',
        queryParameters: {if (includeInactive) 'include_inactive': true},
      ),
    );
    return Product.fromJson(_object(response.data));
  }

  Future<Product> createProduct(Map<String, Object?> values) async {
    final response = await _request(
      () => _client.post('/api/v1/products', data: values),
    );
    return Product.fromJson(_object(response.data));
  }

  Future<Product> updateProduct(int id, Map<String, Object?> values) async {
    final response = await _request(
      () => _client.patch('/api/v1/products/$id', data: values),
    );
    return Product.fromJson(_object(response.data));
  }

  Future<void> deactivateProduct(int id) async {
    await _request(() => _client.delete('/api/v1/products/$id'));
  }

  Future<Response<dynamic>> _request(
    Future<Response<dynamic>> Function() request,
  ) async {
    try {
      return await request();
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}

Map<String, dynamic> _object(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, value) {
      if (key is! String) {
        throw const FormatException('Invalid response object');
      }
      return MapEntry(key, value);
    });
  }
  throw const FormatException('Invalid response from server');
}
