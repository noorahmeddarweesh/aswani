import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/env.dart';
import '../../core/network/api_client.dart';
import 'data/datasources/challenges_datasource.dart';
import 'data/datasources/challenges_mock_datasource.dart';
import 'data/datasources/challenges_remote_datasource.dart';
import 'data/repositories/challenges_repository_impl.dart';
import 'domain/repositories/challenges_repository.dart';

/// The only place that chooses mock or remote for challenges.
final challengesDataSourceProvider = Provider<ChallengesDataSource>(
  (ref) => Env.useMocks
      ? ChallengesMockDataSource()
      : ChallengesRemoteDataSource(ref.watch(apiClientProvider)),
);

final challengesRepositoryProvider = Provider<ChallengesRepository>(
  (ref) => ChallengesRepositoryImpl(ref.watch(challengesDataSourceProvider)),
);
