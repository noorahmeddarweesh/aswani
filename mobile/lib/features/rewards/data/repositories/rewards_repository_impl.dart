import '../../../../core/result/guard.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/rewards.dart';
import '../../domain/repositories/rewards_repository.dart';
import '../datasources/rewards_datasource.dart';
import '../models/rewards_dtos.dart';

class RewardsRepositoryImpl implements RewardsRepository {
  RewardsRepositoryImpl(this._source);

  final RewardsDataSource _source;

  @override
  Future<Result<RewardSummary>> getSummary() => guard(
    () async => RewardsDtos.summary(
      (await _source.getSummary())['data'] as Map<String, dynamic>,
    ),
  );

  @override
  Future<Result<RewardPage<Reward>>> getRewards({
    RewardCategory? category,
    int page = 1,
    int limit = 20,
  }) => guard(
    () async => RewardsDtos.page(
      await _source.getRewards(
        category: category?.wire,
        page: page,
        limit: limit,
      ),
      RewardsDtos.reward,
    ),
  );

  @override
  Future<Result<RewardDetail>> getReward(String id) => guard(
    () async => RewardsDtos.detail(
      (await _source.getReward(id))['data'] as Map<String, dynamic>,
    ),
  );

  @override
  Future<Result<RewardRedemptionResult>> redeem(
    String id,
    String idempotencyKey,
  ) => guard(
    () async => RewardsDtos.redemptionResult(
      (await _source.redeem(id, idempotencyKey))['data']
          as Map<String, dynamic>,
    ),
  );

  @override
  Future<Result<RewardPage<Redemption>>> getRedemptions({
    RedemptionStatus status = RedemptionStatus.active,
    int page = 1,
    int limit = 20,
  }) => guard(
    () async => RewardsDtos.page(
      await _source.getRedemptions(
        status: status.wire,
        page: page,
        limit: limit,
      ),
      RewardsDtos.redemption,
    ),
  );

  @override
  Future<Result<Redemption>> useRedemption(String id) => guard(
    () async => RewardsDtos.redemption(
      (await _source.useRedemption(id))['data'] as Map<String, dynamic>,
    ),
  );
}
