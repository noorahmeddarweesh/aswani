import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/env.dart';
import '../../core/network/api_client.dart';
import 'data/datasources/travel_diary_datasource.dart';
import 'data/datasources/travel_diary_mock_datasource.dart';
import 'data/datasources/travel_diary_remote_datasource.dart';
import 'data/repositories/travel_diary_repository_impl.dart';
import 'domain/repositories/travel_diary_repository.dart';

/// The only place that chooses mock or remote for the Travel Diary.
final travelDiaryDataSourceProvider = Provider<TravelDiaryDataSource>(
  (ref) => Env.useMocks
      ? TravelDiaryMockDataSource()
      : TravelDiaryRemoteDataSource(ref.watch(apiClientProvider)),
);

final travelDiaryRepositoryProvider = Provider<TravelDiaryRepository>(
  (ref) => TravelDiaryRepositoryImpl(ref.watch(travelDiaryDataSourceProvider)),
);
