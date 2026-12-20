import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/env.dart';
import '../../core/network/api_client.dart';
import '../../core/session/session_controller.dart';
import 'data/datasources/leaderboard_datasource.dart';
import 'data/datasources/leaderboard_mock_datasource.dart';
import 'data/datasources/leaderboard_remote_datasource.dart';
import 'data/repositories/leaderboard_repository_impl.dart';
import 'domain/repositories/leaderboard_repository.dart';

/// The only place that chooses mock or remote for the Leaderboard.
final leaderboardDataSourceProvider = Provider<LeaderboardDataSource>(
  (ref) => Env.useMocks
      ? LeaderboardMockDataSource(
          meName: ref.read(sessionProvider)?.displayName ?? 'You',
        )
      : LeaderboardRemoteDataSource(ref.watch(apiClientProvider)),
);

final leaderboardRepositoryProvider = Provider<LeaderboardRepository>(
  (ref) => LeaderboardRepositoryImpl(ref.watch(leaderboardDataSourceProvider)),
);
