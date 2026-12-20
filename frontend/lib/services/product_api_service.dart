import 'dart:convert';

import 'package:http/http.dart' as http;

class ProductApiService {
  static const String baseUrl = 'http://127.0.0.1:8000';

  final http.Client _client;

  ProductApiService({http.Client? client}) : _client = client ?? http.Client();

  Future<List<Map<String, dynamic>>> fetchProducts({
    required String token,
  }) async {
    final url = Uri.parse(
      '$baseUrl/api/v1/products?offset=0&limit=50&is_active=true',
    );

    final response = await _client.get(
      url,
      headers: {'Accept': 'application/json', 'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final List<dynamic> products = data['items'];

      return products
          .map((product) => Map<String, dynamic>.from(product))
          .toList();
    }

    if (response.statusCode == 401) {
      throw Exception('Session expired. Please log in again.');
    }

    throw Exception('Failed to load products. Status: ${response.statusCode}');
  }
}
