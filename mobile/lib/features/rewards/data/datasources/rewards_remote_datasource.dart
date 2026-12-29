import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import 'rewards_datasource.dart';

class RewardsRemoteDataSource implements RewardsDataSource {
  RewardsRemoteDataSource(this._client);

  final Dio _client;

  @override
  Future<Map<String, dynamic>> getSummary() => apiCall(() async {
    final response = await _client.get<Map<String, dynamic>>(
      '/rewards/summary',
    );
    return response.data!;
  });

  @override
  Future<Map<String, dynamic>> getRewards({
    String? category,
    required int page,
    required int limit,
  }) => apiCall(() async {
    final response = await _client.get<Map<String, dynamic>>(
      '/rewards',
      queryParameters: {
        if (category != null && category.isNotEmpty) 'category': category,
        'page': page,
        'limit': limit,
      },
    );
    return response.data!;
  });

  @override
  Future<Map<String, dynamic>> getReward(String id) => apiCall(() async {
    final response = await _client.get<Map<String, dynamic>>('/rewards/$id');
    return response.data!;
  });

  @override
  Future<Map<String, dynamic>> redeem(String id, String idempotencyKey) =>
      apiCall(() async {
        final response = await _client.post<Map<String, dynamic>>(
          '/rewards/$id/redeem',
          options: Options(headers: {'Idempotency-Key': idempotencyKey}),
        );
        return response.data!;
      });

  @override
  Future<Map<String, dynamic>> getRedemptions({
    required String status,
    required int page,
    required int limit,
  }) => apiCall(() async {
    final response = await _client.get<Map<String, dynamic>>(
      '/rewards/redemptions',
      queryParameters: {'status': status, 'page': page, 'limit': limit},
    );
    return response.data!;
  });

  @override
  Future<Map<String, dynamic>> useRedemption(String id) => apiCall(() async {
    final response = await _client.post<Map<String, dynamic>>(
      '/rewards/redemptions/$id/use',
    );
    return response.data!;
  });
}
