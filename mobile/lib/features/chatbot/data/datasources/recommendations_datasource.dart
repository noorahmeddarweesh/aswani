import '../models/recommendation_dto.dart';

abstract interface class RecommendationsDataSource {
  Future<RecommendationPageDto> getRecommendations({
    required String interest,
    String? query,
    int page = 1,
    int limit = 10,
  });
}
