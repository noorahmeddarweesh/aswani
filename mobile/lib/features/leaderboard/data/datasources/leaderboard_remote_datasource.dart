import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import 'leaderboard_datasource.dart';

/// Leaderboard endpoints of the real API (contract v0.4, Leaderboard).
class LeaderboardRemoteDataSource implements LeaderboardDataSource {
  LeaderboardRemoteDataSource(this._client);

  final Dio _client;

  @override
  Future<Map<String, dynamic>> getBoard(String board, String period) =>
      apiCall(() async {
        final r = await _client.get<Map<String, dynamic>>(
          '/leaderboard',
          queryParameters: {'board': board, 'period': period},
        );
        return r.data!['data'] as Map<String, dynamic>;
      });

  @override
  Future<Map<String, dynamic>> getEntry(
    String board,
    String id,
    String period,
  ) => apiCall(() async {
    final r = await _client.get<Map<String, dynamic>>(
      '/leaderboard/$board/$id',
      queryParameters: {'period': period},
    );
    return r.data!['data'] as Map<String, dynamic>;
  });
}
