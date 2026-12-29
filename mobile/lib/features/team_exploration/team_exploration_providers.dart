import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/env.dart';
import '../../core/network/api_client.dart';
import '../../core/session/session_controller.dart';
import 'data/datasources/team_datasource.dart';
import 'data/datasources/team_mock_datasource.dart';
import 'data/datasources/team_remote_datasource.dart';
import 'data/repositories/team_repository_impl.dart';
import 'domain/repositories/team_repository.dart';

/// The only place that chooses mock or remote for Team Exploration.
final teamDataSourceProvider = Provider<TeamDataSource>(
  (ref) => Env.useMocks
      ? TeamMockDataSource(
          userId: ref.watch(sessionProvider)?.userId ?? 'u_laila',
          userName: ref.watch(sessionProvider)?.displayName ?? 'Laila Hassan',
        )
      : TeamRemoteDataSource(ref.watch(apiClientProvider)),
);

final teamRepositoryProvider = Provider<TeamRepository>(
  (ref) => TeamRepositoryImpl(ref.watch(teamDataSourceProvider)),
);
