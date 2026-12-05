import '../../../../core/pagination/paged.dart';
import '../../../../core/result/guard.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notifications_repository.dart';
import '../datasources/notifications_datasource.dart';
import '../models/notification_dto.dart';

class NotificationsRepositoryImpl implements NotificationsRepository {
  NotificationsRepositoryImpl(this._source);

  final NotificationsDataSource _source;

  @override
  Future<Result<Paged<AppNotification>>> getNotifications({int page = 1}) =>
      guard(
        () async =>
            (await _source.getNotifications(page: page))
                .map((j) => NotificationDto(j).toEntity()),
      );

  @override
  Future<Result<int>> getUnreadCount() => guard(_source.getUnreadCount);

  @override
  Future<Result<void>> markRead(String id) => guard(() => _source.markRead(id));

  @override
  Future<Result<void>> markAllRead() => guard(_source.markAllRead);

  @override
  Future<Result<void>> clearAll() => guard(_source.clearAll);
}
