import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/env.dart';
import '../../core/network/api_client.dart';
import 'data/datasources/passport_datasource.dart';
import 'data/datasources/passport_mock_datasource.dart';
import 'data/datasources/passport_remote_datasource.dart';
import 'data/repositories/passport_repository_impl.dart';
import 'domain/repositories/passport_repository.dart';

/// The only place that chooses mock or remote for the Passport.
final passportDataSourceProvider = Provider<PassportDataSource>(
  (ref) => Env.useMocks
      ? PassportMockDataSource()
      : PassportRemoteDataSource(ref.watch(apiClientProvider)),
);

final passportRepositoryProvider = Provider<PassportRepository>(
  (ref) => PassportRepositoryImpl(ref.watch(passportDataSourceProvider)),
);
