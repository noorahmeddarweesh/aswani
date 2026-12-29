import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/env.dart';
import '../../core/network/api_client.dart';
import 'data/datasources/rewards_datasource.dart';
import 'data/datasources/rewards_mock_datasource.dart';
import 'data/datasources/rewards_remote_datasource.dart';
import 'data/repositories/rewards_repository_impl.dart';
import 'domain/repositories/rewards_repository.dart';

final rewardsDataSourceProvider = Provider<RewardsDataSource>(
  (ref) => Env.useMocks
      ? RewardsMockDataSource()
      : RewardsRemoteDataSource(ref.watch(apiClientProvider)),
);

final rewardsRepositoryProvider = Provider<RewardsRepository>(
  (ref) => RewardsRepositoryImpl(ref.watch(rewardsDataSourceProvider)),
);
