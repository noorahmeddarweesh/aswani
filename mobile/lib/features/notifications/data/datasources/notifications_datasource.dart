import '../../../../core/pagination/paged.dart';

/// Notification endpoints (contract v0.4 proposal, Notifications). Returns
/// the JSON `data` objects; the repository maps them.
abstract interface class NotificationsDataSource {
  /// GET /api/notifications?page=&limit=
  Future<Paged<Map<String, dynamic>>> getNotifications({int page = 1});

  /// GET /api/notifications/unread-count -> `{ count }`
  Future<int> getUnreadCount();

  /// POST /api/notifications/{id}/read
  Future<void> markRead(String id);

  /// POST /api/notifications/read-all
  Future<void> markAllRead();

  /// DELETE /api/notifications (204)
  Future<void> clearAll();
}
