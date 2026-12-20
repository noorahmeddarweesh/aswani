import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import 'hidden_gems_datasource.dart';

/// Hidden Gems endpoints of the real API (contract v0.4, Hidden Gems).
class HiddenGemsRemoteDataSource implements HiddenGemsDataSource {
  HiddenGemsRemoteDataSource(this._client);

  final Dio _client;

  Map<String, dynamic> _data(Response<Map<String, dynamic>> r) =>
      r.data!['data'] as Map<String, dynamic>;

  @override
  Future<List<Map<String, dynamic>>> getGems() => apiCall(() async {
    final r = await _client.get<Map<String, dynamic>>('/gems');
    return [
      for (final e in r.data!['data'] as List<dynamic>)
        e as Map<String, dynamic>,
    ];
  });

  @override
  Future<Map<String, dynamic>> getSummary() => apiCall(
    () async => _data(await _client.get<Map<String, dynamic>>('/gems/summary')),
  );

  @override
  Future<Map<String, dynamic>> getGem(String id) => apiCall(
    () async => _data(await _client.get<Map<String, dynamic>>('/gems/$id')),
  );

  @override
  Future<Map<String, dynamic>> revealClue(String id) => apiCall(
    () async =>
        _data(await _client.post<Map<String, dynamic>>('/gems/$id/clues')),
  );

  @override
  Future<Map<String, dynamic>> revealDestination(String id) => apiCall(
    () async =>
        _data(await _client.post<Map<String, dynamic>>('/gems/$id/reveal')),
  );

  @override
  Future<Map<String, dynamic>> checkIn(String id, Map<String, dynamic> body) =>
      apiCall(
        () async => _data(
          await _client.post<Map<String, dynamic>>(
            '/gems/$id/check-in',
            data: body,
          ),
        ),
      );
}
