import 'dart:async';

import 'package:aswani/core/config/app_settings.dart';
import 'package:aswani/core/errors/failure.dart';
import 'package:aswani/core/l10n/generated/app_localizations_en.dart';
import 'package:aswani/core/result/result.dart';
import 'package:aswani/core/router/app_router.dart';
import 'package:aswani/core/session/session_controller.dart';
import 'package:aswani/features/notifications/data/datasources/notifications_datasource.dart';
import 'package:aswani/features/notifications/data/datasources/notifications_mock_datasource.dart';
import 'package:aswani/features/notifications/data/datasources/notifications_remote_datasource.dart';
import 'package:aswani/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:aswani/features/notifications/domain/entities/app_notification.dart';
import 'package:aswani/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:aswani/features/notifications/presentation/viewmodels/notifications_view_model.dart';
import 'package:aswani/features/notifications/presentation/widgets/notification_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/pump_app.dart';

T _ok<T>(Result<T> r) => (r as Success<T>).value;

Future<(ProviderContainer, GoRouter)> _home(
  WidgetTester tester, {
  NotificationsDataSource? source,
}) async {
  final container = await pumpApp(
    tester,
    mocks: fastMocks(notifications: source),
  );
  container
      .read(sessionProvider.notifier)
      .signedIn(
        const Session(
          userId: 'u_1',
          displayName: 'Laila Hassan',
          hasPreferences: true,
        ),
      );
  await tester.pumpAndSettle();
  final router = container.read(appRouterProvider)..go('/home');
  await tester.pumpAndSettle();
  return (container, router);
}

/// Fails every call: for the error state.
class _Failing implements NotificationsDataSource {
  @override
  Future<Never> getNotifications({int page = 1}) async =>
      throw const AppExceptionForTest();
  @override
  Future<int> getUnreadCount() async => 0;
  @override
  Future<void> markRead(String id) async {}
  @override
  Future<void> markAllRead() async {}
  @override
  Future<void> clearAll() async {}
}

class AppExceptionForTest implements Exception {
  const AppExceptionForTest();
}

void main() {
  group('days and times', () {
    final now = DateTime(2026, 12, 4, 15);
    test('today, yesterday, earlier by calendar day', () {
      expect(
        dayOf(DateTime(2026, 12, 4, 0, 5), now: now),
        NotificationDay.today,
      );
      expect(
        dayOf(DateTime(2026, 12, 3, 23, 59), now: now),
        NotificationDay.yesterday,
      );
      expect(
        dayOf(DateTime(2026, 12, 2, 12), now: now),
        NotificationDay.earlier,
      );
    });

    test('labels: minutes, hours, Yesterday, days, then the date', () {
      final l10n = AppLocalizationsEn();
      String t(DateTime d) => notificationTime(l10n, d, now: now);
      expect(t(now.subtract(const Duration(seconds: 20))), 'now');
      expect(t(now.subtract(const Duration(minutes: 5))), '5 minutes ago');
      expect(t(now.subtract(const Duration(hours: 1))), '1 hour ago');
      expect(t(DateTime(2026, 12, 3, 9)), 'Yesterday');
      expect(t(DateTime(2026, 12, 1, 9)), '3 days ago');
      expect(t(DateTime(2026, 11, 20, 9)), '20/11/2026');
    });

    test('groups keep the order and skip empty days', () {
      AppNotification n(String id, DateTime at) => AppNotification(
        id: id,
        type: NotificationType.other,
        titleEn: id,
        titleAr: id,
        bodyEn: '',
        bodyAr: '',
        createdAt: at,
        isRead: false,
      );
      final groups = groupByDay([
        n('a', DateTime(2026, 12, 4, 10)),
        n('b', DateTime(2026, 12, 1, 10)),
      ], now: now);
      expect(groups.map((g) => g.$1), [
        NotificationDay.today,
        NotificationDay.earlier,
      ]);
    });
  });

  group('repository on the mock', () {
    late NotificationsRepositoryImpl repo;
    setUp(
      () => repo = NotificationsRepositoryImpl(
        NotificationsMockDataSource(delay: Duration.zero),
      ),
    );

    test('6 unread; read one, then all; clear empties the list', () async {
      expect(_ok(await repo.getUnreadCount()), 6);
      await repo.markRead('n_team');
      expect(_ok(await repo.getUnreadCount()), 5);
      await repo.markAllRead();
      expect(_ok(await repo.getUnreadCount()), 0);
      await repo.clearAll();
      expect(_ok(await repo.getNotifications()).items, isEmpty);
    });

    test('an unknown id is NOTIFICATION_NOT_FOUND', () async {
      final r = await repo.markRead('nope');
      expect((r as Error).failure.code, ErrorCodes.notificationNotFound);
    });

    test('an unknown type still maps, as "other"', () {
      expect(NotificationType.fromWire('brand_new'), NotificationType.other);
      expect(
        NotificationType.fromWire('hidden_gem'),
        NotificationType.hiddenGem,
      );
    });

    test('a challenge opens that challenge, or the list', () {
      AppNotification n(String? ref) => AppNotification(
        id: 'n',
        type: NotificationType.challenge,
        titleEn: '',
        titleAr: '',
        bodyEn: '',
        bodyAr: '',
        createdAt: DateTime.utc(2026),
        isRead: false,
        refId: ref,
      );
      expect(notificationTarget(n('d_photo')), '/quests/d_photo');
      expect(notificationTarget(n(null)), '/quests');
    });
  });

  test('remote follows the contract: paths, methods and shapes', () async {
    final api = FakeApi((r) {
      return switch ((r.method, r.path)) {
        ('GET', '/notifications') => reply(200, {
          'data': [
            {
              'id': 'n1',
              'type': 'community',
              'title_en': 'A new comment',
              'title_ar': 'تعليق جديد',
              'body_en': 'Omar replied',
              'body_ar': 'ردّ عمر',
              'ref_id': 'p_1',
              'is_read': false,
              'created_at': '2026-12-04T10:00:00Z',
            },
          ],
          'meta': {'page': 1, 'limit': 20, 'total': 1, 'total_pages': 1},
        }),
        ('GET', '/notifications/unread-count') => reply(200, {
          'data': {'count': 1},
        }),
        ('POST', '/notifications/n1/read') => reply(200, {
          'data': {'id': 'n1', 'is_read': true},
        }),
        ('POST', '/notifications/read-all') => reply(200, {
          'data': {'unread_count': 0},
        }),
        ('DELETE', '/notifications') => reply(204),
        _ => reply(404, apiError('NOT_FOUND')),
      };
    });
    final repo = NotificationsRepositoryImpl(
      NotificationsRemoteDataSource(api.client()),
    );
    final page = _ok(await repo.getNotifications());
    final n = page.items.single;
    expect(n.type, NotificationType.community);
    expect(n.refId, 'p_1');
    expect(n.title('ar'), 'تعليق جديد');
    expect(api.requests.first.queryParameters, {'page': 1, 'limit': 20});
    expect(_ok(await repo.getUnreadCount()), 1);
    expect(await repo.markRead('n1'), isA<Success<void>>());
    expect(await repo.markAllRead(), isA<Success<void>>());
    expect(await repo.clearAll(), isA<Success<void>>());
    expect(api.requests.map((r) => '${r.method} ${r.path}'), [
      'GET /notifications',
      'GET /notifications/unread-count',
      'POST /notifications/n1/read',
      'POST /notifications/read-all',
      'DELETE /notifications',
    ]);
  });

  testWidgets('Home bell shows 6; the list has Today, Yesterday, Earlier', (
    tester,
  ) async {
    // Anchor the relative mock events at noon so early-morning runs keep
    // the weekly item in Yesterday and the next section below it.
    final today = DateTime.now();
    final (_, router) = await _home(
      tester,
      source: NotificationsMockDataSource(
        delay: Duration.zero,
        now: () => DateTime(today.year, today.month, today.day, 12),
      ),
    );
    expect(find.byTooltip('Notifications, 6 unread'), findsOneWidget);
    expect(find.text('6'), findsOneWidget);

    await tester.tap(find.byTooltip('Notifications, 6 unread'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/notifications');
    expect(find.text('Everything new, close to you.'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('6 unread')), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    final list = find
        .descendant(
          of: find.byType(NotificationsScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Weekly rankings updated'),
      300,
      scrollable: list,
    );
    expect(find.text('Yesterday'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('Earlier'),
      300,
      scrollable: list,
    );
    expect(find.text('Earlier'), findsOneWidget);
    // The bar stays.
    expect(find.bySemanticsLabel('Open discoveries'), findsOneWidget);
  });

  testWidgets('tapping one opens what it is about and marks it read', (
    tester,
  ) async {
    final (container, router) = await _home(tester);
    unawaited(router.push('/notifications'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Contribution accepted'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/contribute/mine');
    final list = container.read(notificationsProvider).value!.items;
    expect(list.firstWhere((n) => n.id == 'n_contribution').isRead, isTrue);
    final sub = container.listen(unreadNotificationsProvider, (_, _) {});
    await tester.pumpAndSettle();
    expect(sub.read().value, 5);
  });

  testWidgets('Mark all as read, then Clear (after confirming)', (
    tester,
  ) async {
    final (container, router) = await _home(tester);
    unawaited(router.push('/notifications'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mark all as read'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('6 unread')), findsNothing);
    final sub = container.listen(unreadNotificationsProvider, (_, _) {});
    await tester.pumpAndSettle();
    expect(sub.read().value, 0);

    await tester.tap(find.text('Clear notifications'));
    await tester.pumpAndSettle();
    expect(find.text('Clear all notifications?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Clear'));
    await tester.pumpAndSettle();
    expect(
      find.text("You're all caught up. New updates will show here."),
      findsOneWidget,
    );
    expect(find.text('Clear notifications'), findsNothing);
  });

  testWidgets('a failure shows Try again', (tester) async {
    final (_, router) = await _home(tester, source: _Failing());
    unawaited(router.push('/notifications'));
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('Arabic: headline and groups', (tester) async {
    final (container, router) = await _home(tester);
    container.read(localeProvider.notifier).setLocale(LocaleController.arabic);
    unawaited(router.push('/notifications'));
    await tester.pumpAndSettle();
    expect(find.text('كل جديد، قريب منك.'), findsOneWidget);
    expect(find.text('اليوم'), findsOneWidget);
    expect(find.text('دعوة للاستكشاف معًا'), findsOneWidget);
  });
}
