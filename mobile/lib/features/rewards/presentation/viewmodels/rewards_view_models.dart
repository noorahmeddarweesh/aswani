import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/result/result.dart';
import '../../domain/entities/rewards.dart';
import '../../rewards_providers.dart';

T _value<T>(Result<T> result) => switch (result) {
  Success(:final value) => value,
  Error(:final failure) => throw failure,
};

final rewardsSummaryProvider = FutureProvider.autoDispose<RewardSummary>(
  (ref) async => _value(await ref.read(rewardsRepositoryProvider).getSummary()),
);

final rewardsCatalogProvider = FutureProvider.autoDispose
    .family<RewardPage<Reward>, (RewardCategory?, int, int)>(
      (ref, query) async => _value(
        await ref
            .read(rewardsRepositoryProvider)
            .getRewards(category: query.$1, page: query.$2, limit: query.$3),
      ),
    );

final rewardDetailProvider = FutureProvider.autoDispose
    .family<RewardDetail, String>(
      (ref, id) async =>
          _value(await ref.read(rewardsRepositoryProvider).getReward(id)),
    );

final rewardRedemptionsProvider = FutureProvider.autoDispose
    .family<RewardPage<Redemption>, (RedemptionStatus, int, int)>(
      (ref, query) async => _value(
        await ref
            .read(rewardsRepositoryProvider)
            .getRedemptions(status: query.$1, page: query.$2, limit: query.$3),
      ),
    );

class RewardDetailViewModel extends AsyncNotifier<RewardDetail?> {
  RewardDetailViewModel(this.id);

  final String id;

  @override
  Future<RewardDetail?> build() async =>
      _value(await ref.read(rewardsRepositoryProvider).getReward(id));

  String createIdempotencyKey() {
    final random = Random();
    return 'reward-$id-${DateTime.now().microsecondsSinceEpoch}-${random.nextInt(1 << 32)}';
  }

  Future<Result<RewardRedemptionResult>> redeem(String idempotencyKey) =>
      ref.read(rewardsRepositoryProvider).redeem(id, idempotencyKey);
}

final rewardDetailViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<RewardDetailViewModel, RewardDetail?, String>(
      RewardDetailViewModel.new,
    );

class RewardMineViewModel extends AsyncNotifier<RewardPage<Redemption>> {
  RewardMineViewModel(this.status);

  final RedemptionStatus status;

  @override
  Future<RewardPage<Redemption>> build() async => _value(
    await ref
        .read(rewardsRepositoryProvider)
        .getRedemptions(status: status, page: 1, limit: 20),
  );

  Future<Result<Redemption>> useRedemption(String id) async {
    final result = await ref.read(rewardsRepositoryProvider).useRedemption(id);
    if (result case Success()) {
      ref.invalidate(rewardsSummaryProvider);
      ref.invalidateSelf();
    }
    return result;
  }
}

final rewardMineViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<RewardMineViewModel, RewardPage<Redemption>, RedemptionStatus>(
      RewardMineViewModel.new,
    );
