import 'package:dio/dio.dart';
import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import 'transaction_models.dart';

final transactionRepositoryProvider = Provider<TransactionRepository>(
  (ref) => TransactionRepository(ref.watch(apiClientProvider)),
);

class TransactionRepository {
  const TransactionRepository(this._client);

  final Dio _client;

  Future<TransactionPage> listTransactions(
    TransactionKind kind, {
    int offset = 0,
    int limit = 50,
  }) async {
    final response = await _request(
      () => _client.get(
        kind.endpoint,
        queryParameters: {'offset': offset, 'limit': limit},
      ),
    );
    return TransactionPage.fromJson(_object(response.data), kind);
  }

  Future<ShopTransaction> createTransaction(
    TransactionKind kind, {
    required String? party,
    required DateTime? date,
    required List<Map<String, Object?>> lines,
  }) async {
    final response = await _request(
      () => _client.post(
        kind.endpoint,
        data: {
          kind.partyField: party,
          kind.dateField: date?.toIso8601String(),
          'lines': lines,
        },
      ),
    );
    return ShopTransaction.fromJson(_object(response.data), kind);
  }

  Future<ShopTransaction> updateTransaction(
    TransactionKind kind,
    int transactionId, {
    required String? party,
    required DateTime? date,
  }) async {
    final response = await _request(
      () => _client.patch(
        '${kind.endpoint}/$transactionId',
        data: {kind.partyField: party, kind.dateField: date?.toIso8601String()},
      ),
    );
    return ShopTransaction.fromJson(_object(response.data), kind);
  }

  Future<ShopTransaction> cancelTransaction(
    TransactionKind kind,
    int transactionId, {
    String? reason,
  }) async {
    final response = await _request(
      () => _client.post(
        '${kind.endpoint}/$transactionId/cancel',
        data: {
          'reason': reason?.trim().isEmpty == true ? null : reason?.trim(),
        },
      ),
    );
    return ShopTransaction.fromJson(_object(response.data), kind);
  }

  Future<ShopTransaction> addLine(
    TransactionKind kind,
    int transactionId,
    Map<String, Object?> values,
  ) async {
    final response = await _request(
      () => _client.post('${kind.endpoint}/$transactionId/lines', data: values),
    );
    return ShopTransaction.fromJson(_object(response.data), kind);
  }

  Future<ShopTransaction> updateLine(
    TransactionKind kind,
    int transactionId,
    int lineId,
    Map<String, Object?> values,
  ) async {
    final response = await _request(
      () => _client.patch(
        '${kind.endpoint}/$transactionId/lines/$lineId',
        data: values,
      ),
    );
    return ShopTransaction.fromJson(_object(response.data), kind);
  }

  Future<ShopTransaction> deleteLine(
    TransactionKind kind,
    int transactionId,
    int lineId,
  ) async {
    final response = await _request(
      () => _client.delete('${kind.endpoint}/$transactionId/lines/$lineId'),
    );
    return ShopTransaction.fromJson(_object(response.data), kind);
  }

  Future<Uint8List> downloadSaleBill(int saleId) async {
    final response = await _request(
      () => _client.get(
        '/api/v1/sales/$saleId/bill.pdf',
        options: Options(responseType: ResponseType.bytes),
      ),
    );
    if (response.data is! List<int>) {
      throw const FormatException('Invalid PDF response');
    }
    return Uint8List.fromList(response.data as List<int>);
  }

  Future<StockPage> listStock({
    int offset = 0,
    int limit = 100,
    String? search,
    int? categoryId,
    bool? isActive,
    bool lowStockOnly = false,
  }) async {
    final queryParameters = <String, Object>{'offset': offset, 'limit': limit};
    final normalizedSearch = search?.trim();
    if (normalizedSearch != null && normalizedSearch.isNotEmpty) {
      queryParameters['search'] = normalizedSearch;
    }
    if (categoryId != null) queryParameters['category_id'] = categoryId;
    if (isActive != null) queryParameters['is_active'] = isActive;
    if (lowStockOnly) queryParameters['low_stock_only'] = true;

    final response = await _request(
      () => _client.get('/api/v1/stock', queryParameters: queryParameters),
    );
    return StockPage.fromJson(_object(response.data));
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
