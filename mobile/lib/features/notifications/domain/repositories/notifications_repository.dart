import '../../../../core/pagination/paged.dart';
import '../../../../core/result/result.dart';
import '../entities/app_notification.dart';

abstract interface class NotificationsRepository {
  /// Newest first.
  Future<Result<Paged<AppNotification>>> getNotifications({int page = 1});

  Future<Result<int>> getUnreadCount();

  Future<Result<void>> markRead(String id);

  Future<Result<void>> markAllRead();

  /// Removes every notification of the user.
  Future<Result<void>> clearAll();
}
