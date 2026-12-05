import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import 'local_hero_datasource.dart';

/// Local Hero endpoint of the real API (contract v0.4, Local Hero).
class LocalHeroRemoteDataSource implements LocalHeroDataSource {
  LocalHeroRemoteDataSource(this._client);

  final Dio _client;

  @override
  Future<Map<String, dynamic>> getJourney() => apiCall(() async {
    final r = await _client.get<Map<String, dynamic>>('/local-hero');
    return r.data!['data'] as Map<String, dynamic>;
  });
}
