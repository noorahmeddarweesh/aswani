import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/pagination/paged.dart';
import 'notifications_datasource.dart';

/// Notification endpoints of the real API (contract v0.4, Notifications).
class NotificationsRemoteDataSource implements NotificationsDataSource {
  NotificationsRemoteDataSource(this._client);

  final Dio _client;

  @override
  Future<Paged<Map<String, dynamic>>> getNotifications({int page = 1}) =>
      apiCall(() async {
        final r = await _client.get<Map<String, dynamic>>(
          '/notifications',
          queryParameters: {'page': page, 'limit': kPageSize},
        );
        return Paged.fromJson(r.data!, (e) => e);
      });

  @override
  Future<int> getUnreadCount() => apiCall(() async {
    final r = await _client.get<Map<String, dynamic>>(
      '/notifications/unread-count',
    );
    return (r.data!['data'] as Map<String, dynamic>)['count'] as int;
  });

  @override
  Future<void> markRead(String id) => apiCall(
    () => _client.post<Map<String, dynamic>>('/notifications/$id/read'),
  );

  @override
  Future<void> markAllRead() => apiCall(
    () => _client.post<Map<String, dynamic>>('/notifications/read-all'),
  );

  @override
  Future<void> clearAll() =>
      apiCall(() => _client.delete<void>('/notifications'));
}
