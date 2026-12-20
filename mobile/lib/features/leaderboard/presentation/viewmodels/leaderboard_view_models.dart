import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/result/result.dart';
import '../../domain/entities/leaderboard.dart';
import '../../leaderboard_providers.dart';

T _value<T>(Result<T> result) => switch (result) {
  Success(:final value) => value,
  Error(:final failure) => throw failure,
};

final leaderboardProvider = FutureProvider.autoDispose
    .family<Leaderboard, (LeaderBoard, LeaderPeriod)>(
      (ref, key) async => _value(
        await ref.read(leaderboardRepositoryProvider).getBoard(key.$1, key.$2),
      ),
    );

final leaderDetailProvider = FutureProvider.autoDispose
    .family<LeaderDetail, (LeaderBoard, String, LeaderPeriod)>(
      (ref, key) async => _value(
        await ref
            .read(leaderboardRepositoryProvider)
            .getEntry(key.$1, key.$2, key.$3),
      ),
    );
