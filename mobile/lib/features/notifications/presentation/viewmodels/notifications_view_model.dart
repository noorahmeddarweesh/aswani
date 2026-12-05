import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/pagination/paged.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/app_notification.dart';
import '../../notifications_providers.dart';

/// The three groups of the list.
enum NotificationDay { today, yesterday, earlier }

/// Which group a notification falls in, by the phone's calendar day.
NotificationDay dayOf(DateTime time, {DateTime? now}) {
  final local = time.toLocal();
  final today = now ?? DateTime.now();
  final startOfToday = DateTime(today.year, today.month, today.day);
  if (!local.isBefore(startOfToday)) return NotificationDay.today;
  final startOfYesterday = DateTime(today.year, today.month, today.day - 1);
  if (!local.isBefore(startOfYesterday)) return NotificationDay.yesterday;
  return NotificationDay.earlier;
}

/// Groups a newest-first list, keeping the order and skipping empty groups.
List<(NotificationDay, List<AppNotification>)> groupByDay(
  List<AppNotification> items, {
  DateTime? now,
}) {
  final groups = <NotificationDay, List<AppNotification>>{};
  for (final n in items) {
    (groups[dayOf(n.createdAt, now: now)] ??= []).add(n);
  }
  return [
    for (final day in NotificationDay.values)
      if (groups[day] case final list?) (day, list),
  ];
}

/// The unread count on the Home bell.
final unreadNotificationsProvider = FutureProvider.autoDispose<int>((
  ref,
) async {
  final result = await ref
      .read(notificationsRepositoryProvider)
      .getUnreadCount();
  return switch (result) {
    Success(:final value) => value,
    Error(:final failure) => throw failure,
  };
});

/// The list, with paging. Reading or clearing changes the list at once and
/// rolls back if the server refuses.
class NotificationsViewModel extends AsyncNotifier<Paged<AppNotification>> {
  @override
  Future<Paged<AppNotification>> build() async {
    final result = await ref
        .read(notificationsRepositoryProvider)
        .getNotifications();
    return switch (result) {
      Success(:final value) => value,
      Error(:final failure) => throw failure,
    };
  }

  bool _loadingMore = false;

  int get unread => state.value?.items.where((n) => !n.isRead).length ?? 0;

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || _loadingMore) return;
    _loadingMore = true;
    final result = await ref
        .read(notificationsRepositoryProvider)
        .getNotifications(page: current.page + 1);
    _loadingMore = false;
    if (!ref.mounted) return;
    if (result case Success(:final value)) {
      final seen = {for (final n in current.items) n.id};
      state = AsyncData(
        Paged(
          items: [
            ...current.items,
            ...value.items.where((n) => !seen.contains(n.id)),
          ],
          page: value.page,
          totalPages: value.totalPages,
          total: value.total,
        ),
      );
    }
  }

  void _replace(List<AppNotification> items) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      Paged(
        items: items,
        page: current.page,
        totalPages: current.totalPages,
        total: current.total,
      ),
    );
  }

  /// Marks one as read. Returns the error code when it fails.
  Future<String?> markRead(String id) async {
    final before = state.value?.items;
    if (before == null) return null;
    final target = before.where((n) => n.id == id).firstOrNull;
    if (target == null || target.isRead) return null;
    _replace([for (final n in before) n.id == id ? n.read() : n]);
    final result = await ref.read(notificationsRepositoryProvider).markRead(id);
    if (!ref.mounted) return null;
    switch (result) {
      case Success():
        ref.invalidate(unreadNotificationsProvider);
        return null;
      case Error(:final failure):
        _replace(before);
        return failure.code;
    }
  }

  /// Marks all as read. Returns the error code when it fails.
  Future<String?> markAllRead() async {
    final before = state.value?.items;
    if (before == null || before.every((n) => n.isRead)) return null;
    _replace([for (final n in before) n.read()]);
    final result = await ref
        .read(notificationsRepositoryProvider)
        .markAllRead();
    if (!ref.mounted) return null;
    switch (result) {
      case Success():
        ref.invalidate(unreadNotificationsProvider);
        return null;
      case Error(:final failure):
        _replace(before);
        return failure.code;
    }
  }

  /// Removes them all. Returns the error code when it fails.
  Future<String?> clearAll() async {
    final current = state.value;
    if (current == null || current.items.isEmpty) return null;
    final result = await ref.read(notificationsRepositoryProvider).clearAll();
    if (!ref.mounted) return null;
    switch (result) {
      case Success():
        state = const AsyncData(Paged(items: [], page: 1, totalPages: 1));
        ref.invalidate(unreadNotificationsProvider);
        return null;
      case Error(:final failure):
        return failure.code;
    }
  }
}

final notificationsProvider =
    AsyncNotifierProvider.autoDispose<
      NotificationsViewModel,
      Paged<AppNotification>
    >(NotificationsViewModel.new);
