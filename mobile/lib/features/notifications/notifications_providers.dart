import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/env.dart';
import '../../core/network/api_client.dart';
import 'data/datasources/notifications_datasource.dart';
import 'data/datasources/notifications_mock_datasource.dart';
import 'data/datasources/notifications_remote_datasource.dart';
import 'data/repositories/notifications_repository_impl.dart';
import 'domain/repositories/notifications_repository.dart';

/// The only place that chooses mock or remote for Notifications.
final notificationsDataSourceProvider = Provider<NotificationsDataSource>(
  (ref) => Env.useMocks
      ? NotificationsMockDataSource()
      : NotificationsRemoteDataSource(ref.watch(apiClientProvider)),
);

final notificationsRepositoryProvider = Provider<NotificationsRepository>(
  (ref) =>
      NotificationsRepositoryImpl(ref.watch(notificationsDataSourceProvider)),
);
