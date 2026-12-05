import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/upload.dart';
import 'challenges_datasource.dart';

/// Challenge endpoints of the real API (contract v0.4, Challenges).
class ChallengesRemoteDataSource implements ChallengesDataSource {
  ChallengesRemoteDataSource(this._client);

  final Dio _client;

  Map<String, dynamic> _data(Response<Map<String, dynamic>> r) =>
      r.data!['data'] as Map<String, dynamic>;

  @override
  Future<List<Map<String, dynamic>>> getChallenges() => apiCall(() async {
    final r = await _client.get<Map<String, dynamic>>('/challenges');
    return [
      for (final e in r.data!['data'] as List<dynamic>)
        e as Map<String, dynamic>,
    ];
  });

  @override
  Future<Map<String, dynamic>> getChallenge(String id) => apiCall(
    () async =>
        _data(await _client.get<Map<String, dynamic>>('/challenges/$id')),
  );

  @override
  Future<Map<String, dynamic>> start(String id) => apiCall(
    () async => _data(
      await _client.post<Map<String, dynamic>>('/challenges/$id/start'),
    ),
  );

  @override
  Future<Map<String, dynamic>> logProgress(
    String id, {
    String? placeId,
    String? text,
    UploadFile? photo,
  }) => apiCall(
    () async => _data(
      await _client.post<Map<String, dynamic>>(
        '/challenges/$id/progress',
        data: photo != null
            ? buildFormData(filesField: 'photo', files: [photo])
            : {'place_id': ?placeId, 'text': ?text},
      ),
    ),
  );

  @override
  Future<Map<String, dynamic>> claim(String id) => apiCall(
    () async => _data(
      await _client.post<Map<String, dynamic>>('/challenges/$id/claim'),
    ),
  );
}
