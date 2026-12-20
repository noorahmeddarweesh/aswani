import 'dart:async';

import 'package:aswani/core/config/app_settings.dart';
import 'package:aswani/core/errors/failure.dart';
import 'package:aswani/core/result/result.dart';
import 'package:aswani/core/router/app_router.dart';
import 'package:aswani/core/session/session_controller.dart';
import 'package:aswani/features/leaderboard/data/datasources/leaderboard_mock_datasource.dart';
import 'package:aswani/features/leaderboard/data/datasources/leaderboard_remote_datasource.dart';
import 'package:aswani/features/leaderboard/data/repositories/leaderboard_repository_impl.dart';
import 'package:aswani/features/leaderboard/domain/entities/leaderboard.dart';
import 'package:aswani/features/leaderboard/presentation/screens/leaderboard_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/pump_app.dart';

T _ok<T>(Result<T> r) => (r as Success<T>).value;
Failure _fail<T>(Result<T> r) => (r as Error<T>).failure;

Future<(ProviderContainer, GoRouter)> _signedIn(WidgetTester tester) async {
  final container = await pumpApp(tester);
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

void main() {
  group('mock, as the contract says', () {
    final repo = LeaderboardRepositoryImpl(
      LeaderboardMockDataSource(delay: Duration.zero, meName: 'Laila'),
    );

    test('explorers by XP, best first, the user marked', () async {
      final b = _ok(
        await repo.getBoard(LeaderBoard.explorers, LeaderPeriod.weekly),
      );
      expect(b.entries.first.name, 'Mariam Hassan');
      expect(b.entries.map((e) => e.rank), [1, 2, 3, 4, 5, 6, 7]);
      final me = b.entries.singleWhere((e) => e.isMe);
      expect((me.name, me.rank, me.value), ('Laila', 4, 1280));
    });

    test('periods and boards differ; XP and reputation apart', () async {
      final month = _ok(
        await repo.getBoard(LeaderBoard.explorers, LeaderPeriod.monthly),
      );
      expect(month.entries.first.value, 4800);
      final rep = _ok(
        await repo.getBoard(LeaderBoard.contributors, LeaderPeriod.allTime),
      );
      expect(rep.entries.first.value, 930);
      expect(rep.entries.every((e) => e.explorerRank == null), isTrue);
      final teams = _ok(
        await repo.getBoard(LeaderBoard.teams, LeaderPeriod.weekly),
      );
      expect(teams.entries.first.name, 'Nile Friends');
    });

    test('an entry, or LEADER_NOT_FOUND', () async {
      final d = _ok(
        await repo.getEntry(
          LeaderBoard.explorers,
          'u_mariam',
          LeaderPeriod.weekly,
        ),
      );
      expect((d.entry.rank, d.achievements.isNotEmpty), (1, true));
      expect(d.progress, inInclusiveRange(0, 1));
      final missing = await repo.getEntry(
        LeaderBoard.teams,
        'u_mariam',
        LeaderPeriod.weekly,
      );
      expect(_fail(missing).code, ErrorCodes.leaderNotFound);
    });
  });

  test('remote follows the contract: query and shapes', () async {
    final api = FakeApi((r) {
      return switch ((r.method, r.path)) {
        ('GET', '/leaderboard') => reply(200, {
          'data': {
            'board': 'contributors',
            'period': 'monthly',
            'entries': [
              {'id': 'u1', 'rank': 1, 'name': 'Mariam', 'value': 372},
            ],
            'me': {
              'id': 'me',
              'rank': 40,
              'name': 'Laila',
              'value': 34,
              'is_me': true,
            },
          },
        }),
        _ => reply(404, apiError('LEADER_NOT_FOUND')),
      };
    });
    final repo = LeaderboardRepositoryImpl(
      LeaderboardRemoteDataSource(api.client()),
    );
    final b = _ok(
      await repo.getBoard(LeaderBoard.contributors, LeaderPeriod.monthly),
    );
    expect(api.requests.last.queryParameters, {
      'board': 'contributors',
      'period': 'monthly',
    });
    expect((b.entries.single.value, b.me!.rank, b.me!.isMe), (372, 40, true));
    final gone = await repo.getEntry(
      LeaderBoard.teams,
      'x',
      LeaderPeriod.allTime,
    );
    expect(api.requests.last.queryParameters, {'period': 'all_time'});
    expect(_fail(gone).code, ErrorCodes.leaderNotFound);
  });

  testWidgets('"+" > Leaderboard: periods, boards and a row', (tester) async {
    final (_, router) = await _signedIn(tester);
    await tester.tap(find.bySemanticsLabel('Open discoveries'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leaderboard'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/leaderboard');
    expect(find.text('We explore, and rise together.'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'^Mariam Hassan, #1, 2400 XP')),
      findsOneWidget,
    );

    await tester.tap(find.text('Monthly'));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(RegExp(r'^Mariam Hassan, #1, 4800 XP')),
      findsOneWidget,
    );

    await tester.tap(find.text('Contributors'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('Reputation Points')), findsWidgets);

    await tester.tap(find.text('Explorers'));
    await tester.pumpAndSettle();
    final me = find.bySemanticsLabel(RegExp(r'^#4, Laila Hassan, .*you$'));
    await tester.scrollUntilVisible(
      me,
      200,
      scrollable: find
          .descendant(
            of: find.byType(LeaderboardScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(me);
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/leaderboard/explorers/me');
    expect(find.text('XP · #4'), findsOneWidget);
    expect(find.text('Latest achievements'), findsOneWidget);
  });

  testWidgets('Arabic: right to left', (tester) async {
    final (container, router) = await _signedIn(tester);
    container.read(localeProvider.notifier).setLocale(LocaleController.arabic);
    unawaited(router.push('/leaderboard'));
    await tester.pumpAndSettle();
    expect(find.text('لوحة الترتيب'), findsOneWidget);
    expect(find.text('نستكشف، ونرتقي معًا.'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(LeaderboardScreen))),
      TextDirection.rtl,
    );
  });
}
