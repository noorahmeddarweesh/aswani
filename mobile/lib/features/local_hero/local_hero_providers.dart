import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/env.dart';
import '../../core/network/api_client.dart';
import '../../core/result/result.dart';
import 'data/datasources/local_hero_datasource.dart';
import 'data/datasources/local_hero_mock_datasource.dart';
import 'data/datasources/local_hero_remote_datasource.dart';
import 'data/repositories/local_hero_repository_impl.dart';
import 'domain/entities/local_hero.dart';
import 'domain/repositories/local_hero_repository.dart';

/// The only place that chooses mock or remote for Local Hero.
final localHeroDataSourceProvider = Provider<LocalHeroDataSource>(
  (ref) => Env.useMocks
      ? LocalHeroMockDataSource()
      : LocalHeroRemoteDataSource(ref.watch(apiClientProvider)),
);

final localHeroRepositoryProvider = Provider<LocalHeroRepository>(
  (ref) => LocalHeroRepositoryImpl(ref.watch(localHeroDataSourceProvider)),
);

final localHeroProvider = FutureProvider.autoDispose<LocalHero>((ref) async {
  return switch (await ref.read(localHeroRepositoryProvider).getJourney()) {
    Success(:final value) => value,
    Error(:final failure) => throw failure,
  };
});
