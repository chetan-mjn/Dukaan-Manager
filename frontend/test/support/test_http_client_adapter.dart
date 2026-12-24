import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

class TestHttpClientAdapter implements HttpClientAdapter {
  TestHttpClientAdapter(this.responseFor);

  final Object? Function(RequestOptions options) responseFor;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      jsonEncode(responseFor(options)),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Dio testDio(TestHttpClientAdapter adapter) =>
    Dio(BaseOptions(baseUrl: 'http://backend.test'))
      ..httpClientAdapter = adapter;
