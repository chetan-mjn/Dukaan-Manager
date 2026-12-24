import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import 'account_models.dart';

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => AccountRepository(ref.watch(apiClientProvider)),
);

class AccountRepository {
  const AccountRepository(this._client);

  final Dio _client;

  Future<List<CustomerAccount>> listCustomers({
    String? search,
    bool? isActive,
  }) async {
    final term = search?.trim();
    final queryParameters = <String, Object>{
      'offset': 0,
      'limit': 100,
    };
    if (term?.isNotEmpty == true) queryParameters['search'] = term!;
    if (isActive != null) queryParameters['is_active'] = isActive;
    final response = await _request(
      () => _client.get(
        '/api/v1/customers',
        queryParameters: queryParameters,
      ),
    );
    final data = _object(response.data);
    final items = data['items'];
    if (items is! List) throw const FormatException('Invalid customer list');
    return [
      for (final item in items)
        CustomerAccount.fromJson(_object(item)),
    ];
  }

  Future<CustomerAccount> createCustomer(Map<String, Object?> values) async {
    final response =
        await _request(() => _client.post('/api/v1/customers', data: values));
    return CustomerAccount.fromJson(_object(response.data));
  }

  Future<CustomerAccount> updateCustomer(
    int id,
    Map<String, Object?> values,
  ) async {
    final response = await _request(
      () => _client.patch('/api/v1/customers/$id', data: values),
    );
    return CustomerAccount.fromJson(_object(response.data));
  }

  Future<List<LedgerEntry>> customerLedger(int customerId) async {
    final response = await _request(
      () => _client.get('/api/v1/customers/$customerId/ledger'),
    );
    if (response.data is! List) {
      throw const FormatException('Invalid customer ledger');
    }
    return [
      for (final item in response.data as List)
        LedgerEntry.fromJson(_object(item)),
    ];
  }

  Future<void> recordCustomerPayment(
    int customerId,
    Map<String, Object?> values,
  ) async {
    await _request(
      () => _client.post(
        '/api/v1/customers/$customerId/payments',
        data: values,
      ),
    );
  }

  Future<List<SupplierAccount>> listSuppliers({
    String? search,
    bool? isActive,
  }) async {
    final term = search?.trim();
    final queryParameters = <String, Object>{
      'offset': 0,
      'limit': 100,
    };
    if (term?.isNotEmpty == true) queryParameters['search'] = term!;
    if (isActive != null) queryParameters['is_active'] = isActive;
    final response = await _request(
      () => _client.get(
        '/api/v1/suppliers',
        queryParameters: queryParameters,
      ),
    );
    final data = _object(response.data);
    final items = data['items'];
    if (items is! List) throw const FormatException('Invalid supplier list');
    return [
      for (final item in items)
        SupplierAccount.fromJson(_object(item)),
    ];
  }

  Future<SupplierAccount> createSupplier(
    Map<String, Object?> values,
  ) async {
    final response =
        await _request(() => _client.post('/api/v1/suppliers', data: values));
    return SupplierAccount.fromJson(_object(response.data));
  }

  Future<SupplierAccount> updateSupplier(
    int id,
    Map<String, Object?> values,
  ) async {
    final response = await _request(
      () => _client.patch('/api/v1/suppliers/$id', data: values),
    );
    return SupplierAccount.fromJson(_object(response.data));
  }

  Future<List<LedgerEntry>> supplierLedger(int supplierId) async {
    final response = await _request(
      () => _client.get('/api/v1/suppliers/$supplierId/ledger'),
    );
    if (response.data is! List) {
      throw const FormatException('Invalid supplier ledger');
    }
    return [
      for (final item in response.data as List)
        LedgerEntry.fromJson(_object(item)),
    ];
  }

  Future<void> recordSupplierPayment(
    int supplierId,
    Map<String, Object?> values,
  ) async {
    await _request(
      () => _client.post(
        '/api/v1/suppliers/$supplierId/payments',
        data: values,
      ),
    );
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
    return value.map((key, value) => MapEntry(key as String, value));
  }
  throw const FormatException('Invalid response object');
}
