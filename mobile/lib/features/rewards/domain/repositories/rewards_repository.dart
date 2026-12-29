import '../../../../core/result/result.dart';
import '../entities/rewards.dart';

abstract interface class RewardsRepository {
  Future<Result<RewardSummary>> getSummary();
  Future<Result<RewardPage<Reward>>> getRewards({
    RewardCategory? category,
    int page,
    int limit,
  });
  Future<Result<RewardDetail>> getReward(String id);
  Future<Result<RewardRedemptionResult>> redeem(
    String id,
    String idempotencyKey,
  );
  Future<Result<RewardPage<Redemption>>> getRedemptions({
    RedemptionStatus status,
    int page,
    int limit,
  });
  Future<Result<Redemption>> useRedemption(String id);
}
