import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/env.dart';
import '../../core/network/api_client.dart';
import 'data/datasources/hidden_gems_datasource.dart';
import 'data/datasources/hidden_gems_mock_datasource.dart';
import 'data/datasources/hidden_gems_remote_datasource.dart';
import 'data/repositories/hidden_gems_repository_impl.dart';
import 'domain/repositories/hidden_gems_repository.dart';

/// The only place that chooses mock or remote for Hidden Gems.
final hiddenGemsDataSourceProvider = Provider<HiddenGemsDataSource>(
  (ref) => Env.useMocks
      ? HiddenGemsMockDataSource()
      : HiddenGemsRemoteDataSource(ref.watch(apiClientProvider)),
);

final hiddenGemsRepositoryProvider = Provider<HiddenGemsRepository>(
  (ref) => HiddenGemsRepositoryImpl(ref.watch(hiddenGemsDataSourceProvider)),
);
