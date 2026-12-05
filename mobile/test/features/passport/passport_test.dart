import 'dart:async';

import 'package:aswani/core/config/app_settings.dart';
import 'package:aswani/core/errors/failure.dart';
import 'package:aswani/core/location/check_in.dart';
import 'package:aswani/core/location/geo.dart';
import 'package:aswani/core/location/location_service.dart';
import 'package:aswani/core/result/result.dart';
import 'package:aswani/core/router/app_router.dart';
import 'package:aswani/core/session/session_controller.dart';
import 'package:aswani/features/passport/data/datasources/passport_mock_datasource.dart';
import 'package:aswani/features/passport/data/datasources/passport_remote_datasource.dart';
import 'package:aswani/features/passport/data/repositories/passport_repository_impl.dart';
import 'package:aswani/features/passport/domain/entities/passport.dart';
import 'package:aswani/features/passport/presentation/screens/passport_collection_screen.dart';
import 'package:aswani/features/passport/presentation/screens/passport_screen.dart';
import 'package:aswani/features/passport/presentation/screens/stamp_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/pump_app.dart';

T _ok<T>(Result<T> r) => (r as Success<T>).value;
Failure _fail<T>(Result<T> r) => (r as Error<T>).failure;

const _philae = GeoPoint(24.0255, 32.8844);
const _cairo = GeoPoint(30.0444, 31.2357);

class _FakeLocation implements LocationService {
  _FakeLocation(this.result);
  final LocationResult result;
  @override
  Future<LocationResult> current() async => result;
}

Future<(ProviderContainer, GoRouter)> _signedIn(
  WidgetTester tester, {
  LocationService? location,
}) async {
  final container = await pumpApp(
    tester,
    mocks: location == null ? null : fastMocks(location: location),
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
  group('check-in rules', () {
    test('distance and area', () {
      const nubianMuseum = GeoPoint(24.0796, 32.8888);
      final d = distanceInMeters(_philae, nubianMuseum);
      expect(d, inInclusiveRange(5900, 6200));
      const area = CheckInArea(_philae);
      expect(area.contains(const GeoPoint(24.0265, 32.8844)), isTrue);
      expect(area.contains(nubianMuseum), isFalse);
    });

    test('codes', () {
      expect(CheckInRules.normalize(' syenu-philae '), 'SYENU-PHILAE');
      expect(CheckInRules.checkCode(''), 'REQUIRED');
      expect(CheckInRules.checkCode('PHILAE'), 'INVALID');
      expect(CheckInRules.checkCode('syenu-philae'), isNull);
      expect(const CodeCheckIn('SYENU-PHILAE').toJson(), {
        'method': 'code',
        'code': 'SYENU-PHILAE',
      });
      expect(const GpsCheckIn(_philae, accuracyMeters: 12.4).toJson(), {
        'method': 'gps',
        'latitude': 24.0255,
        'longitude': 32.8844,
        'accuracy_m': 12,
      });
    });
  });

  group('rules (mock, as the contract says)', () {
    late PassportRepositoryImpl repo;
    setUp(
      () => repo = PassportRepositoryImpl(
        PassportMockDataSource(delay: Duration.zero),
      ),
    );

    test('starts empty: rank 4 Nile Explorer, 12 stamps to find', () async {
      final s = _ok(await repo.getSummary());
      expect(
        (s.stamps, s.totalStamps, s.visited, s.achievements),
        (0, 12, 0, 0),
      );
      expect((s.xp, s.rank, s.rankTitle('en')), (1240, 4, 'Nile Explorer'));
      expect(s.recent, isEmpty);
      final temples = _ok(await repo.getStamps(StampCategory.temples));
      expect(temples.map((t) => t.id), ['philae', 'kom_ombo']);
      expect(temples.first.isCollected, isFalse);
    });

    test('the place code is never sent to the app', () async {
      final json = await PassportMockDataSource(delay: Duration.zero)
          .getStamp('philae');
      expect(json.keys.any((k) => k.startsWith('_')), isFalse);
      expect(json.values.contains('SYENU-PHILAE'), isFalse);
    });

    test('a code collects the stamp once, with XP and achievements', () async {
      final wrong = _fail(
        await repo.checkIn('philae', const CodeCheckIn('SYENU-KOMOMBO')),
      );
      expect(wrong.fieldErrors, {'code': 'INVALID'});

      final done = _ok(
        await repo.checkIn('philae', const CodeCheckIn('SYENU-PHILAE')),
      );
      expect(done.stamp.isCollected, isTrue);
      expect(done.xpAwarded, 80);
      expect(done.unlocked.map((a) => a.id), ['first_stamp']);

      final again = _fail(
        await repo.checkIn('philae', const CodeCheckIn('SYENU-PHILAE')),
      );
      expect(again.code, ErrorCodes.alreadyCollected);

      final s = _ok(await repo.getSummary());
      expect((s.stamps, s.xp, s.achievements), (1, 1320, 1));
      expect(s.recent.single.id, 'philae');

      _ok(await repo.checkIn('kom_ombo', const CodeCheckIn('SYENU-DEMO')));
      final trail = _ok(await repo.getAchievements())
          .firstWhere((a) => a.id == 'temple_trail');
      expect((trail.progress, trail.isUnlocked), (2, true));
    });

    test('GPS must be within the radius', () async {
      final far = _fail(await repo.checkIn('philae', const GpsCheckIn(_cairo)));
      expect(far.fieldErrors, {'location': 'TOO_FAR'});
      final near = _ok(
        await repo.checkIn(
          'philae',
          const GpsCheckIn(GeoPoint(24.0262, 32.8850)),
        ),
      );
      expect(near.stamp.isCollected, isTrue);
      final missing = _fail(
        await repo.checkIn('nope', const CodeCheckIn('SYENU-DEMO')),
      );
      expect(missing.code, ErrorCodes.stampNotFound);
    });
  });

  test('remote follows the contract: paths, bodies and shapes', () async {
    final stamp = {
      'id': 'philae',
      'category': 'temples',
      'name_en': 'Philae Temple',
      'name_ar': 'معبد فيلة',
      'location_en': 'Agilkia Island, Aswan',
      'location_ar': 'جزيرة أجيليكا',
      'about_en': 'Isis.',
      'about_ar': 'إيزيس.',
      'label': 'PHILAE',
      'image': 'https://cdn.test/philae.jpg',
      'xp': 80,
      'latitude': 24.0255,
      'longitude': 32.8844,
      'radius_m': 250,
      'collected_at': null,
    };
    final api = FakeApi((r) {
      return switch ((r.method, r.path)) {
        ('GET', '/passport') => reply(200, {
          'data': {
            'xp': 1240,
            'rank': 4,
            'rank_title_en': 'Nile Explorer',
            'rank_title_ar': 'مستكشف النيل',
            'stamps': 0,
            'total_stamps': 8,
            'visited': 0,
            'achievements': 0,
            'recent_stamps': <Object>[],
          },
        }),
        ('GET', '/passport/stamps') => reply(200, {
          'data': [stamp],
        }),
        ('GET', '/passport/achievements') => reply(200, {
          'data': [
            {
              'id': 'first_stamp',
              'kind': 'stamp',
              'title_en': 'First stamp',
              'title_ar': 'أول ختم',
              'description_en': 'One.',
              'description_ar': 'واحد.',
              'progress': 0,
              'target': 1,
              'unlocked_at': null,
            },
          ],
        }),
        ('POST', '/passport/stamps/philae/check-in') => reply(200, {
          'data': {
            'stamp': {...stamp, 'collected_at': '2026-12-04T10:00:00Z'},
            'xp_awarded': 80,
            'unlocked': <Object>[],
          },
        }),
        _ => reply(404, apiError('STAMP_NOT_FOUND')),
      };
    });
    final repo = PassportRepositoryImpl(PassportRemoteDataSource(api.client()));

    expect(_ok(await repo.getSummary()).rankTitle('ar'), 'مستكشف النيل');
    final stamps = _ok(await repo.getStamps(StampCategory.temples));
    expect(api.requests.last.queryParameters, {'category': 'temples'});
    expect(stamps.single.area.radiusMeters, 250);
    expect(_ok(await repo.getAchievements()).single.isUnlocked, isFalse);

    final done = _ok(
      await repo.checkIn('philae', const CodeCheckIn('SYENU-PHILAE')),
    );
    expect(done.stamp.collectedAt, DateTime.utc(2026, 12, 4, 10));
    expect(api.requests.last.data, {'method': 'code', 'code': 'SYENU-PHILAE'});
    final missing = await repo.getStamp('gone');
    expect(_fail(missing).code, ErrorCodes.stampNotFound);
  });

  testWidgets('"+" > Passport: empty, collect Philae by code, see it', (
    tester,
  ) async {
    final (_, router) = await _signedIn(tester);
    await tester.tap(find.bySemanticsLabel('Open discoveries'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Passport'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/passport');
    expect(find.byType(PassportScreen), findsOneWidget);
    expect(find.text('Laila Hassan'), findsOneWidget);
    expect(find.text('Nile Explorer • Explorer Rank 4'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Stamps: 0')), findsOneWidget);
    await _scrollIn<PassportScreen>(
      tester,
      find.text('Every journey starts with a stamp.'),
    );

    await _scrollIn<PassportScreen>(tester, find.text('Explore Passport'));
    await tester.tap(find.text('Explore Passport'));
    await tester.pumpAndSettle();
    expect(find.byType(PassportCollectionScreen), findsOneWidget);
    await _scrollIn<PassportCollectionScreen>(
      tester,
      find.bySemanticsLabel(RegExp('Philae Temple, Undiscovered · 80 XP')),
    );
    await tester.tap(
      find.bySemanticsLabel(RegExp('Philae Temple, Undiscovered')),
    );
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/passport/stamps/philae');
    expect(find.text('HISTORICAL SITE • SYENU STAMP'), findsOneWidget);

    // Code check-in: Confirm stays off until the code is checked.
    await _scrollIn<StampScreen>(tester, find.text('Place code'));
    await tester.tap(find.text('Place code'));
    await tester.pumpAndSettle();
    final confirm = find.widgetWithText(FilledButton, 'Confirm check-in');
    await _scrollIn<StampScreen>(tester, confirm);
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'philae');
    await tester.tap(find.text('Check code'));
    await tester.pumpAndSettle();
    expect(find.text('Codes look like SYENU-PHILAE.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'syenu-philae');
    await tester.tap(find.text('Check code'));
    await tester.pumpAndSettle();
    await _scrollIn<StampScreen>(tester, confirm);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Stamp collected · +80 XP\n'
        'Achievement unlocked: First stamp',
      ),
      findsOneWidget,
    );
    await _scrollIn<StampScreen>(tester, find.text('Stamp collected'));
    expect(find.text('Stamp collected'), findsOneWidget);

    router.go('/passport');
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('Stamps: 1')), findsOneWidget);
    await _scrollIn<PassportScreen>(tester, find.text('Philae Temple'));
    expect(find.text('Philae Temple'), findsOneWidget);
  });

  testWidgets('GPS: far, then near, then the stamp is collected', (
    tester,
  ) async {
    final location = _FakeLocationSwitch();
    final (_, router) = await _signedIn(tester, location: location);
    unawaited(router.push('/passport/stamps/philae'));
    await tester.pumpAndSettle();
    final confirm = find.widgetWithText(FilledButton, 'Confirm check-in');

    location.result = const LocationFix(_cairo);
    await _scrollIn<StampScreen>(tester, find.text('Check my location'));
    await tester.tap(find.text('Check my location'));
    await tester.pumpAndSettle();
    expect(find.textContaining('km away'), findsOneWidget);
    expect(find.textContaining('within 300 m'), findsOneWidget);
    await _scrollIn<StampScreen>(tester, confirm);
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);

    location.result = const LocationFix(GeoPoint(24.0262, 32.8850));
    await _scrollIn<StampScreen>(tester, find.text('Check my location'));
    await tester.tap(find.text('Check my location'));
    await tester.pumpAndSettle();
    expect(find.textContaining("You're here"), findsOneWidget);
    await _scrollIn<StampScreen>(tester, confirm);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    await _scrollIn<StampScreen>(tester, find.text('Stamp collected'));
    expect(find.text('Stamp collected'), findsOneWidget);
  });

  testWidgets('no location: the app says so and points to the code', (
    tester,
  ) async {
    final (_, router) = await _signedIn(
      tester,
      location: _FakeLocation(
        const LocationUnavailable(LocationProblem.denied),
      ),
    );
    unawaited(router.push('/passport/stamps/philae'));
    await tester.pumpAndSettle();
    await _scrollIn<StampScreen>(tester, find.text('Check my location'));
    await tester.tap(find.text('Check my location'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining("SYENU can't use your location"),
      findsOneWidget,
    );
  });

  testWidgets('Arabic: right to left, Arabic letters', (tester) async {
    final (container, router) = await _signedIn(tester);
    container.read(localeProvider.notifier).setLocale(LocaleController.arabic);
    unawaited(router.push('/passport/collection'));
    await tester.pumpAndSettle();
    expect(find.text('جواز SYENU الرقمي'), findsOneWidget);
    expect(find.text('المعابد'), findsWidgets);
    expect(
      Directionality.of(tester.element(find.byType(PassportCollectionScreen))),
      TextDirection.rtl,
    );
  });

  test('hidden places stay secret until their gem is found', () async {
    final repo = PassportRepositoryImpl(
      PassportMockDataSource(delay: Duration.zero),
    );
    final hidden = _ok(await repo.getStamps(StampCategory.hiddenPlaces));
    expect(hidden, hasLength(4));
    final first = hidden.first;
    expect((first.isSecret, first.gemId), (true, 'quiet_island'));
    expect((first.name('en'), first.image, first.label), ('', '', ''));
    final refused = _fail(
      await repo.checkIn(first.id, const CodeCheckIn('SYENU-DEMO')),
    );
    expect(refused.code, ErrorCodes.gemNotRevealed);
  });

  testWidgets('trophy opens Explorer Achievements: count and badges', (
    tester,
  ) async {
    final (_, router) = await _signedIn(tester);
    unawaited(router.push('/passport'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Explorer Achievements'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/passport/achievements');
    expect(find.text('0 achievements completed'), findsOneWidget);
    expect(find.text('Nile Explorer'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('First stamp.*0 of 1', dotAll: true)),
      findsOneWidget,
    );
  });

  testWidgets('a secret hidden place opens its gem hunt', (tester) async {
    final (_, router) = await _signedIn(tester);
    unawaited(router.push('/passport/collection?category=hidden_places'));
    await tester.pumpAndSettle();
    expect(find.text('Hidden places'), findsWidgets);
    final secret = find.bySemanticsLabel(
      RegExp('Find the gem, Follow the clues first'),
    );
    await tester.scrollUntilVisible(
      secret.first,
      200,
      scrollable: find
          .descendant(
            of: find.byType(PassportCollectionScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(secret.first);
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/gems/quiet_island');
  });
}

class _FakeLocationSwitch implements LocationService {
  LocationResult result = const LocationUnavailable(
    LocationProblem.unsupported,
  );
  @override
  Future<LocationResult> current() async => result;
}
