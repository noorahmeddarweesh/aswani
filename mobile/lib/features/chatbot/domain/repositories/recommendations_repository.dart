import '../../../../core/result/result.dart';
import '../entities/recommendation.dart';

abstract interface class RecommendationsRepository {
  Future<Result<RecommendationPage>> getRecommendations({
    required RecommendationInterest interest,
    String? query,
    int page = 1,
    int limit = 10,
  });
}
