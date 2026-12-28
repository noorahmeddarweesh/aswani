import 'dart:convert';
import 'dart:typed_data';

import 'package:aswani/core/network/failover_interceptor.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _Handler = Future<ResponseBody> Function(RequestOptions options);

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);

  final _Handler handler;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Map<String, dynamic> body, {int status = 200}) =>
    ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );

void main() {
  const railwayUrl = 'https://aswani-api.up.railway.app/api';
  const ngrokUrl = 'https://criteria-kindness-unfasten.ngrok-free.dev/api';

  test('uses primary URL and adds ngrok header only for ngrok hosts', () async {
    final adapter = _FakeAdapter((_) async => _json({'ok': true}));
    final retryClient = Dio()..httpClientAdapter = adapter;
    final dio = Dio(BaseOptions(baseUrl: railwayUrl))
      ..httpClientAdapter = adapter
      ..interceptors.add(
        FailoverInterceptor(
          primaryBaseUrl: railwayUrl,
          fallbackBaseUrl: ngrokUrl,
          retryClient: retryClient,
        ),
      );

    final res = await dio.get<Map<String, dynamic>>('/health');
    expect(res.data?['ok'], isTrue);
    expect(adapter.requests.single.baseUrl, railwayUrl);
    expect(
      adapter.requests.single.headers.containsKey('ngrok-skip-browser-warning'),
      isFalse,
    );
  });

  test('fails over to fallback on connectionError or 502 and sticks', () async {
    final adapter = _FakeAdapter((options) async {
      if (options.baseUrl == railwayUrl) {
        throw DioException.connectionError(
          requestOptions: options,
          reason: 'offline',
        );
      }
      return _json({'from': 'ngrok'});
    });
    final retryClient = Dio()..httpClientAdapter = adapter;
    final interceptor = FailoverInterceptor(
      primaryBaseUrl: railwayUrl,
      fallbackBaseUrl: ngrokUrl,
      retryClient: retryClient,
    );
    final dio = Dio(BaseOptions(baseUrl: railwayUrl))
      ..httpClientAdapter = adapter
      ..interceptors.add(interceptor);

    final first = await dio.get<Map<String, dynamic>>('/places');
    expect(first.data?['from'], 'ngrok');
    expect(interceptor.activeBaseUrl, ngrokUrl);
    expect(adapter.requests.last.headers['ngrok-skip-browser-warning'], 'true');

    // Subsequent requests go directly to the newly active URL.
    await dio.get<Map<String, dynamic>>('/places');
    expect(adapter.requests.last.baseUrl, ngrokUrl);
  });

  test('does not fail over on normal HTTP 404 errors', () async {
    final adapter = _FakeAdapter(
      (_) async => _json({'error': 'missing'}, status: 404),
    );
    final retryClient = Dio()..httpClientAdapter = adapter;
    final interceptor = FailoverInterceptor(
      primaryBaseUrl: railwayUrl,
      fallbackBaseUrl: ngrokUrl,
      retryClient: retryClient,
    );
    final dio = Dio(BaseOptions(baseUrl: railwayUrl))
      ..httpClientAdapter = adapter
      ..interceptors.add(interceptor);

    await expectLater(
      dio.get<Map<String, dynamic>>('/missing'),
      throwsA(isA<DioException>()),
    );
    expect(adapter.requests, hasLength(1));
    expect(interceptor.activeBaseUrl, railwayUrl);
  });
}
