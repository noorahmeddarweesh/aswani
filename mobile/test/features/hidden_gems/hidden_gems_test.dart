import 'dart:async';

import 'package:aswani/core/config/app_settings.dart';
import 'package:aswani/core/errors/app_exception.dart';
import 'package:aswani/core/errors/failure.dart';
import 'package:aswani/core/location/check_in.dart';
import 'package:aswani/core/location/geo.dart';
import 'package:aswani/core/location/location_service.dart';
import 'package:aswani/core/result/result.dart';
import 'package:aswani/core/router/app_router.dart';
import 'package:aswani/core/session/session_controller.dart';
import 'package:aswani/features/hidden_gems/data/datasources/hidden_gems_mock_datasource.dart';
import 'package:aswani/features/hidden_gems/data/datasources/hidden_gems_remote_datasource.dart';
import 'package:aswani/features/hidden_gems/data/repositories/hidden_gems_repository_impl.dart';
import 'package:aswani/features/hidden_gems/domain/entities/hidden_gem.dart';
import 'package:aswani/features/hidden_gems/presentation/screens/gem_clues_screen.dart';
import 'package:aswani/features/hidden_gems/presentation/screens/gem_screen.dart';
import 'package:aswani/features/hidden_gems/presentation/screens/hidden_gems_screen.dart';
import 'package:aswani/features/quiz/data/datasources/quiz_mock_datasource.dart';
import 'package:aswani/features/quiz/data/repositories/quiz_repository_impl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/pump_app.dart';

T _ok<T>(Result<T> r) => (r as Success<T>).value;
Failure _fail<T>(Result<T> r) => (r as Error<T>).failure;

/// A source whose summary call fails with a contract error.
class _OfflineGems extends HiddenGemsMockDataSource {
  _OfflineGems() : super(delay: Duration.zero);
  @override
  Future<Map<String, dynamic>> getSummary() async =>
      throw const AppException(code: ErrorCodes.noConnection);
}

class _OfflineQuiz extends QuizMockDataSource {
  _OfflineQuiz() : super(delay: Duration.zero);
  @override
  Future<Map<String, dynamic>> getSummary() async =>
      throw const AppException(code: ErrorCodes.noConnection);
}

class _FakeLocation implements LocationService {
  LocationResult result = const LocationFix(GeoPoint(24.0872, 32.8895));
  @override
  Future<LocationResult> current() async => result;
}

Future<(ProviderContainer, GoRouter)> _signedIn(
  WidgetTester tester, {
  List<Override> overrides = const [],
}) async {
  final container = await pumpApp(tester, overrides: overrides);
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

Future<void> _scrollIn<T>(
  WidgetTester tester,
  Finder f, {
  double delta = 200,
}) async {
  await tester.scrollUntilVisible(
    f,
    delta,
    scrollable: find
        .descendant(of: find.byType(T), matching: find.byType(Scrollable))
        .first,
  );
  await tester.pumpAndSettle();
}

void main() {
  group('rules (mock, as the contract says)', () {
    late HiddenGemsRepositoryImpl repo;
    setUp(
      () => repo = HiddenGemsRepositoryImpl(
        HiddenGemsMockDataSource(delay: Duration.zero),
      ),
    );

    test(
      'hub: four gems, nothing found, one clue out on the featured',
      () async {
        final hub = _ok(await repo.getHub());
        expect(hub.gems, hasLength(4));
        expect((hub.discovered, hub.total), (0, 4));
        expect(hub.featured!.gem.id, 'quiet_island');
        expect(hub.featured!.revealedCount, 1);
        expect(hub.tip!.text('en'), contains('ask locally'));
      },
    );

    test('clues and destination stay on the server until revealed', () async {
      final source = HiddenGemsMockDataSource(delay: Duration.zero);
      final row = (await source.getGems()).first;
      expect(row.containsKey('clues'), isFalse);
      expect(row.containsKey('destination'), isFalse);
      final gem = await source.getGem('quiet_island');
      expect(gem['clues'], hasLength(1));
      expect(gem['destination'], isNull);
      expect(gem.keys.any((k) => k.startsWith('_')), isFalse);
    });

    test('the hunt: clues one by one, destination, then check-in', () async {
      expect(
        _fail(await repo.revealDestination('quiet_island')).code,
        ErrorCodes.cluesNotRevealed,
      );
      expect(
        _fail(
          await repo.checkIn('quiet_island', const CodeCheckIn('SYENU-DEMO')),
        ).code,
        ErrorCodes.gemNotRevealed,
      );
      _ok(await repo.revealClue('quiet_island'));
      final all = _ok(await repo.revealClue('quiet_island'));
      expect((all.revealedCount, all.status), (3, GemStatus.cluesRevealed));
      expect(all.clues.last.text('ar'), contains('جزيرة'));
      expect(
        _fail(await repo.revealClue('quiet_island')).code,
        ErrorCodes.noMoreClues,
      );

      final shown = _ok(await repo.revealDestination('quiet_island'));
      expect(shown.status, GemStatus.revealed);
      expect(shown.destination!.name('en'), 'A Quiet Island View');
      expect(shown.destination!.highlights, [
        GemHighlight.nileView,
        GemHighlight.localTip,
        GemHighlight.checkAccess,
      ]);

      final wrong = _fail(
        await repo.checkIn('quiet_island', const CodeCheckIn('SYENU-PHILAE')),
      );
      expect(wrong.fieldErrors, {'code': 'INVALID'});
      final far = _fail(
        await repo.checkIn(
          'quiet_island',
          const GpsCheckIn(GeoPoint(30.04, 31.23)),
        ),
      );
      expect(far.fieldErrors, {'location': 'TOO_FAR'});

      final found = _ok(
        await repo.checkIn(
          'quiet_island',
          const CodeCheckIn('SYENU-QUIET-ISLAND'),
        ),
      );
      expect((found.gem.status, found.xpAwarded), (GemStatus.discovered, 90));
      expect(
        _fail(
          await repo.checkIn('quiet_island', const CodeCheckIn('SYENU-DEMO')),
        ).code,
        ErrorCodes.alreadyDiscovered,
      );
      expect(_ok(await repo.getHub()).discovered, 1);
      expect(_fail(await repo.getGem('nope')).code, ErrorCodes.gemNotFound);
    });

    test('a failed call keeps its own error code (not UNKNOWN)', () async {
      final gems = await HiddenGemsRepositoryImpl(_OfflineGems()).getHub();
      expect(_fail(gems).code, ErrorCodes.noConnection);
      final quiz = await QuizRepositoryImpl(_OfflineQuiz()).getHub();
      expect(_fail(quiz).code, ErrorCodes.noConnection);
    });
  });

  test('remote follows the contract: paths, bodies and shapes', () async {
    final row = {
      'id': 'quiet_island',
      'category': 'quiet_nile',
      'teaser_title_en': 'Where islands whisper to the Nile',
      'teaser_title_ar': 'حيث تهمس الجزر للنيل',
      'teaser_body_en': 'Away.',
      'teaser_body_ar': 'بعيدًا.',
      'hunt_title_en': 'Follow the quiet of the water',
      'hunt_title_ar': 'اتبع هدوء الماء',
      'tag_en': 'Nile edge',
      'tag_ar': 'حافة النيل',
      'image': 'https://cdn.test/gem.jpg',
      'xp': 90,
      'clue_count': 3,
      'revealed_count': 1,
      'status': 'hunting',
      'discovered_at': null,
    };
    final api = FakeApi((r) {
      return switch ((r.method, r.path)) {
        ('GET', '/gems') => reply(200, {
          'data': [row],
        }),
        ('GET', '/gems/summary') => reply(200, {
          'data': {
            'discovered': 0,
            'total': 1,
            'featured_id': 'quiet_island',
            'tip': null,
          },
        }),
        ('POST', '/gems/quiet_island/clues') => reply(200, {
          'data': {
            ...row..remove('revealed_count'),
            'clues': [
              {'number': 1, 'text_en': 'Palms.', 'text_ar': 'نخيل.'},
              {'number': 2, 'text_en': 'Ask.', 'text_ar': 'اسأل.'},
            ],
            'destination': null,
          },
        }),
        ('POST', '/gems/quiet_island/check-in') => reply(200, {
          'data': {
            'gem': {...row, 'status': 'discovered'},
            'xp_awarded': 90,
          },
        }),
        _ => reply(404, apiError('GEM_NOT_FOUND')),
      };
    });
    final repo = HiddenGemsRepositoryImpl(
      HiddenGemsRemoteDataSource(api.client()),
    );
    final hub = _ok(await repo.getHub());
    expect(hub.gems.single.revealedCount, 1);
    expect(hub.tip, isNull);
    final gem = _ok(await repo.revealClue('quiet_island'));
    expect(gem.clues.map((c) => c.number), [1, 2]);
    final found = _ok(
      await repo.checkIn(
        'quiet_island',
        const GpsCheckIn(GeoPoint(24.0872, 32.8895)),
      ),
    );
    expect(found.xpAwarded, 90);
    expect(api.requests.last.data, {
      'method': 'gps',
      'latitude': 24.0872,
      'longitude': 32.8895,
    });
    expect(_fail(await repo.getGem('gone')).code, ErrorCodes.gemNotFound);
  });

  testWidgets('"+" > Hidden Gems: clues, reveal, check in, discovered', (
    tester,
  ) async {
    final (_, router) = await _signedIn(
      tester,
      overrides: [locationServiceProvider.overrideWithValue(_FakeLocation())],
    );
    await tester.tap(find.bySemanticsLabel('Open discoveries'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hidden Gems'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/gems');
    expect(find.byType(HiddenGemsScreen), findsOneWidget);
    expect(find.text('Discover the hidden side of Aswan'), findsOneWidget);

    await tester.tap(find.text('Start hunting'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/gems/quiet_island');
    expect(find.text('A destination waiting to be found'), findsOneWidget);
    expect(find.bySemanticsLabel('1 of 3 clues revealed'), findsOneWidget);

    await _scrollIn<GemScreen>(tester, find.text('Follow the clues'));
    await tester.tap(find.text('Follow the clues'));
    await tester.pumpAndSettle();
    expect(find.byType(GemCluesScreen), findsOneWidget);
    expect(find.text('Reveal clue 2'), findsOneWidget);
    expect(find.text('Reveal the final clue'), findsOneWidget);

    for (var i = 0; i < 2; i++) {
      await _scrollIn<GemCluesScreen>(tester, find.text('Reveal next clue'));
      await tester.tap(find.text('Reveal next clue'));
      await tester.pumpAndSettle();
    }
    await _scrollIn<GemCluesScreen>(tester, find.text('3 of 3 clues revealed'));
    await _scrollIn<GemCluesScreen>(tester, find.text('Reveal destination'));
    await tester.tap(find.text('Reveal destination'));
    await tester.pumpAndSettle();

    expect(router.state.matchedLocation, '/gems/quiet_island');
    expect(find.text('A Quiet Island View'), findsOneWidget);
    expect(find.text('QUIET NILE SPOT • MODERATE DISCOVERY'), findsOneWidget);
    await _scrollIn<GemScreen>(tester, find.text('Check my location'));
    await tester.tap(find.text('Check my location'));
    await tester.pumpAndSettle();
    final confirm = find.widgetWithText(FilledButton, 'Confirm check-in');
    await _scrollIn<GemScreen>(tester, confirm);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(find.text('Hidden gem discovered · +90 XP'), findsOneWidget);
    await _scrollIn<GemScreen>(tester, find.text('Gem discovered'));
    expect(find.text('Gem discovered'), findsOneWidget);

    router.go('/gems');
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('1 of 4 discoveries')), findsOneWidget);
  });

  testWidgets('kinds filter the nearby gems', (tester) async {
    final (_, router) = await _signedIn(tester);
    unawaited(router.push('/gems'));
    await tester.pumpAndSettle();
    await _scrollIn<HiddenGemsScreen>(tester, find.text('Local food'));
    await tester.tap(find.text('Local food'));
    await tester.pumpAndSettle();
    await _scrollIn<HiddenGemsScreen>(
      tester,
      find.text('Where the souq smells of hibiscus'),
    );
    expect(find.text('Colors behind the blue door'), findsNothing);
  });

  testWidgets('Arabic: right to left, Arabic letters', (tester) async {
    final (container, router) = await _signedIn(tester);
    container.read(localeProvider.notifier).setLocale(LocaleController.arabic);
    unawaited(router.push('/gems/quiet_island/clues'));
    await tester.pumpAndSettle();
    expect(find.text('أدلة الاكتشاف'), findsOneWidget);
    expect(find.text('اتبع هدوء الماء'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(GemCluesScreen))),
      TextDirection.rtl,
    );
  });
}
