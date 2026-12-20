import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import 'passport_datasource.dart';

/// Passport endpoints of the real API (contract v0.4, Passport).
class PassportRemoteDataSource implements PassportDataSource {
  PassportRemoteDataSource(this._client);

  final Dio _client;

  Map<String, dynamic> _data(Response<Map<String, dynamic>> r) =>
      r.data!['data'] as Map<String, dynamic>;

  List<Map<String, dynamic>> _list(Response<Map<String, dynamic>> r) => [
    for (final e in r.data!['data'] as List<dynamic>) e as Map<String, dynamic>,
  ];

  @override
  Future<Map<String, dynamic>> getSummary() => apiCall(
    () async => _data(await _client.get<Map<String, dynamic>>('/passport')),
  );

  @override
  Future<List<Map<String, dynamic>>> getStamps(String category) => apiCall(
    () async => _list(
      await _client.get<Map<String, dynamic>>(
        '/passport/stamps',
        queryParameters: {'category': category},
      ),
    ),
  );

  @override
  Future<Map<String, dynamic>> getStamp(String id) => apiCall(
    () async =>
        _data(await _client.get<Map<String, dynamic>>('/passport/stamps/$id')),
  );

  @override
  Future<List<Map<String, dynamic>>> getAchievements() => apiCall(
    () async => _list(
      await _client.get<Map<String, dynamic>>('/passport/achievements'),
    ),
  );

  @override
  Future<Map<String, dynamic>> checkIn(String id, Map<String, dynamic> body) =>
      apiCall(
        () async => _data(
          await _client.post<Map<String, dynamic>>(
            '/passport/stamps/$id/check-in',
            data: body,
          ),
        ),
      );
}
