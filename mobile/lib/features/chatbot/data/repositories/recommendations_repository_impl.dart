import '../../../../core/errors/app_exception.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/recommendation.dart';
import '../../domain/repositories/recommendations_repository.dart';
import '../datasources/recommendations_datasource.dart';
import '../mappers/recommendation_mapper.dart';

class RecommendationsRepositoryImpl implements RecommendationsRepository {
  RecommendationsRepositoryImpl(this._dataSource);

  final RecommendationsDataSource _dataSource;

  Future<Result<T>> _guard<T>(Future<T> Function() call) async {
    try {
      return Result.success(await call());
    } on AppException catch (e) {
      return Result.failure(Failure.fromException(e));
    } on Object {
      return const Result.failure(Failure.unknown);
    }
  }

  @override
  Future<Result<RecommendationPage>> getRecommendations({
    required RecommendationInterest interest,
    String? query,
    int page = 1,
    int limit = 10,
  }) => _guard(() async {
    final dto = await _dataSource.getRecommendations(
      interest: interest.wire,
      query: query,
      page: page,
      limit: limit,
    );
    return RecommendationPage(
      items: dto.data.map((item) => item.toEntity()).toList(),
      page: dto.meta.page,
      limit: dto.meta.limit,
      total: dto.meta.total,
      totalPages: dto.meta.totalPages,
    );
  });
}
