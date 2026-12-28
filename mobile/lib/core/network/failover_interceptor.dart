import 'dart:io';

import 'package:dio/dio.dart';

/// Switches seamlessly between [primaryBaseUrl] and [fallbackBaseUrl] when the
/// active host or tunnel is unreachable (connection failure or 502/503/504).
///
/// Also adds the `ngrok-skip-browser-warning` header whenever the active URL
/// targets an ngrok domain so mobile clients never receive ngrok's HTML
/// interstitial page.
class FailoverInterceptor extends Interceptor {
  FailoverInterceptor({
    required this.primaryBaseUrl,
    required this.fallbackBaseUrl,
    required this.retryClient,
  }) : _activeBaseUrl = primaryBaseUrl;

  final String primaryBaseUrl;
  final String fallbackBaseUrl;
  final Dio retryClient;

  String _activeBaseUrl;

  String get activeBaseUrl => _activeBaseUrl;

  bool get _hasDistinctFallback =>
      fallbackBaseUrl.isNotEmpty && fallbackBaseUrl != primaryBaseUrl;

  static void _applyNgrokHeader(RequestOptions options, String baseUrl) {
    if (baseUrl.contains('ngrok')) {
      options.headers.putIfAbsent('ngrok-skip-browser-warning', () => 'true');
    }
  }

  static bool _isUnreachable(DioException err) {
    if (err.type == DioExceptionType.connectionError ||
        err.type == DioExceptionType.connectionTimeout) {
      return true;
    }
    if (err.type == DioExceptionType.unknown &&
        (err.error is SocketException || err.error is HttpException)) {
      return true;
    }
    final status = err.response?.statusCode;
    return status == 502 || status == 503 || status == 504;
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.baseUrl = _activeBaseUrl;
    _applyNgrokHeader(options, _activeBaseUrl);
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (!_hasDistinctFallback ||
        err.requestOptions.extra['_failoverRetried'] == true ||
        !_isUnreachable(err)) {
      handler.next(err);
      return;
    }

    final nextBaseUrl = _activeBaseUrl == primaryBaseUrl
        ? fallbackBaseUrl
        : primaryBaseUrl;
    _activeBaseUrl = nextBaseUrl;

    final retryOptions = err.requestOptions.copyWith(
      baseUrl: nextBaseUrl,
      extra: {...err.requestOptions.extra, '_failoverRetried': true},
    );
    _applyNgrokHeader(retryOptions, nextBaseUrl);

    try {
      final response = await retryClient.fetch<dynamic>(retryOptions);
      handler.resolve(response);
    } on DioException catch (retryErr) {
      handler.next(retryErr);
    }
  }
}
