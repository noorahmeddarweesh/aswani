import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../models/recommendation_dto.dart';
import 'recommendations_datasource.dart';

class RecommendationsRemoteDataSource implements RecommendationsDataSource {
  RecommendationsRemoteDataSource(this._client);

  final Dio _client;

  @override
  Future<RecommendationPageDto> getRecommendations({
    required String interest,
    String? query,
    int page = 1,
    int limit = 10,
  }) => apiCall(() async {
    final response = await _client.get<Map<String, dynamic>>(
      '/ai/recommendations',
      queryParameters: {
        if (interest.isNotEmpty) 'interest': interest,
        'q': ?query,
        'page': page,
        'limit': limit,
      },
      options: Options(receiveTimeout: aiReceiveTimeout),
    );
    return RecommendationPageDto.fromJson(response.data!);
  });
}
