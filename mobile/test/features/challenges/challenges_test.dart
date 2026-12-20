import 'dart:async';
import 'dart:typed_data';

import 'package:aswani/core/config/app_settings.dart';
import 'package:aswani/core/errors/failure.dart';
import 'package:aswani/core/network/upload.dart';
import 'package:aswani/core/result/result.dart';
import 'package:aswani/core/router/app_router.dart';
import 'package:aswani/core/session/session_controller.dart';
import 'package:aswani/features/challenges/challenges_providers.dart';
import 'package:aswani/features/challenges/data/datasources/challenges_mock_datasource.dart';
import 'package:aswani/features/challenges/data/datasources/challenges_remote_datasource.dart';
import 'package:aswani/features/challenges/data/repositories/challenges_repository_impl.dart';
import 'package:aswani/features/challenges/domain/entities/challenge.dart';
import 'package:aswani/features/challenges/presentation/screens/challenge_screen.dart';
import 'package:aswani/features/challenges/presentation/screens/challenges_screen.dart';
import 'package:aswani/features/challenges/presentation/viewmodels/challenges_view_models.dart';
import 'package:aswani/features/challenges/presentation/widgets/challenge_widgets.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/pump_app.dart';

T _ok<T>(Result<T> r) => (r as Success<T>).value;
String _err<T>(Result<T> r) => (r as Error<T>).failure.code;

final _photo = UploadFile(
  name: 'nile.jpg',
  bytes: Uint8List(8),
  path: '/n.jpg',
);
const _goodReview = 'Lovely place, kind staff and great tea.';

Challenge _challenge(ChallengeAction action) => Challenge(
  id: 'c',
  period: ChallengePeriod.daily,
  action: action,
  titleEn: 't',
  titleAr: 't',
  descriptionEn: 'd',
  descriptionAr: 'd',
  xp: 10,
  target: 1,
  progress: 0,
  status: ChallengeStatus.inProgress,
  endsAt: DateTime(2100),
  places: const [
    ChallengePlace(id: 'philae', nameEn: 'Philae', nameAr: 'فيلة'),
  ],
);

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

Finder _in<T>(Finder f) => find.descendant(of: find.byType(T), matching: f);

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
    late ChallengesRepositoryImpl repo;
    setUp(
      () => repo = ChallengesRepositoryImpl(
        ChallengesMockDataSource(delay: Duration.zero),
      ),
    );

    test('three daily and three weekly; one already claimed', () async {
      final all = _ok(await repo.getChallenges());
      expect(all.where((c) => c.period == ChallengePeriod.daily), hasLength(3));
      expect(
        all.where((c) => c.period == ChallengePeriod.weekly),
        hasLength(3),
      );
      final t = challengeTotals(all);
      expect((t.claimed, t.total, t.xp), (1, 6, 40));
    });

    test('start > log > completed > claim, once', () async {
      expect(
        _err(await repo.logProgress('d_photo', PhotoProof(_photo))),
        ErrorCodes.challengeNotStarted,
      );
      expect(
        _err(await repo.claim('d_photo')),
        ErrorCodes.challengeNotCompleted,
      );
      expect(
        _ok(await repo.start('d_photo')).status,
        ChallengeStatus.inProgress,
      );
      final done = _ok(await repo.logProgress('d_photo', PhotoProof(_photo)));
      expect((done.progress, done.status), (1, ChallengeStatus.completed));
      expect(
        _err(await repo.logProgress('d_photo', PhotoProof(_photo))),
        ErrorCodes.challengeAlreadyDone,
      );

      final claim = _ok(await repo.claim('d_photo'));
      expect(claim.xpAwarded, 50);
      expect(claim.challenge.status, ChallengeStatus.claimed);
      expect(_err(await repo.claim('d_photo')), ErrorCodes.alreadyClaimed);
    });

    test('a weekly challenge needs every step before it completes', () async {
      await repo.start('w_visits');
      for (final (i, place) in ['philae', 'elephantine'].indexed) {
        final c = _ok(await repo.logProgress('w_visits', VisitProof(place)));
        expect((c.progress, c.status), (i + 1, ChallengeStatus.inProgress));
      }
      final c = _ok(
        await repo.logProgress('w_visits', const VisitProof('philae')),
      );
      expect(c.status, ChallengeStatus.completed);
    });

    test('the server refuses bad proof with field codes (422)', () async {
      await repo.start('d_review');
      final short = await repo.logProgress('d_review', const ReviewProof('ok'));
      expect(_err(short), ErrorCodes.validation);
      expect((short as Error).failure.fieldErrors, {'text': 'TOO_SHORT'});

      await repo.start('w_visits');
      final unknown = await repo.logProgress(
        'w_visits',
        const VisitProof('nope'),
      );
      expect((unknown as Error).failure.fieldErrors, {'place_id': 'INVALID'});

      expect(
        _err(await repo.getChallenge('nope')),
        ErrorCodes.challengeNotFound,
      );
    });

    test('an ended challenge refuses start, log and claim', () async {
      var clock = DateTime.now();
      final old = ChallengesRepositoryImpl(
        ChallengesMockDataSource(delay: Duration.zero, now: () => clock),
      );
      _ok(await old.getChallenges());
      clock = clock.add(const Duration(days: 6));
      final c = _ok(await old.getChallenge('w_review'));
      expect(c.status, ChallengeStatus.expired);
      expect(_err(await old.start('w_review')), ErrorCodes.challengeExpired);
      expect(
        _err(await old.logProgress('w_review', const ReviewProof(_goodReview))),
        ErrorCodes.challengeExpired,
      );
      expect(_err(await old.claim('w_review')), ErrorCodes.challengeExpired);
      final claimed = _ok(await old.getChallenge('d_visit'));
      expect(claimed.status, ChallengeStatus.claimed, reason: 'kept');
    });

    test('checkProof: same limits as the server', () {
      final review = _challenge(ChallengeAction.review);
      expect(checkProof(review, null), 'REQUIRED');
      expect(
        checkProof(review, const ReviewProof('  too short  ')),
        'TOO_SHORT',
      );
      expect(checkProof(review, ReviewProof('a' * 501)), 'TOO_LONG');
      expect(checkProof(review, const ReviewProof(_goodReview)), isNull);

      final visit = _challenge(ChallengeAction.visit);
      expect(checkProof(visit, const VisitProof('philae')), isNull);
      expect(checkProof(visit, const VisitProof('cairo')), 'INVALID');

      final photo = _challenge(ChallengeAction.photo);
      expect(checkProof(photo, PhotoProof(_photo)), isNull);
      final pdf = UploadFile(name: 'a.pdf', bytes: Uint8List(4), path: '/a');
      expect(checkProof(photo, PhotoProof(pdf)), isNotNull);
    });
  });

  test('remote follows the contract: paths, bodies and shapes', () async {
    Map<String, dynamic> json(String status, {int progress = 0}) => {
      'id': 'd_review',
      'period': 'daily',
      'action': 'review',
      'title_en': 'A review',
      'title_ar': 'مراجعة',
      'description_en': 'Write one.',
      'description_ar': 'اكتب واحدة.',
      'xp': 60,
      'target': 1,
      'progress': progress,
      'status': status,
      'ends_at': '2026-12-05T00:00:00Z',
      'places': <Object>[],
    };
    final api = FakeApi((r) {
      return switch ((r.method, r.path)) {
        ('GET', '/challenges') => reply(200, {
          'data': [json('not_started')],
        }),
        ('POST', '/challenges/d_review/start') => reply(200, {
          'data': json('in_progress'),
        }),
        ('POST', '/challenges/d_review/progress') => reply(200, {
          'data': json('completed', progress: 1),
        }),
        ('POST', '/challenges/d_review/claim') => reply(200, {
          'data': {'challenge': json('claimed', progress: 1), 'xp_awarded': 60},
        }),
        ('POST', '/challenges/w_photos/progress') => reply(
          409,
          apiError('CHALLENGE_NOT_STARTED'),
        ),
        _ => reply(404, apiError('CHALLENGE_NOT_FOUND')),
      };
    });
    final repo = ChallengesRepositoryImpl(
      ChallengesRemoteDataSource(api.client()),
    );

    final list = _ok(await repo.getChallenges());
    expect(list.single.endsAt, DateTime.utc(2026, 12, 5));
    expect(list.single.title('ar'), 'مراجعة');
    expect(
      _ok(await repo.start('d_review')).status,
      ChallengeStatus.inProgress,
    );

    final done = _ok(
      await repo.logProgress('d_review', const ReviewProof(_goodReview)),
    );
    expect(done.status, ChallengeStatus.completed);
    expect(api.requests.last.data, {'text': _goodReview});

    final claim = _ok(await repo.claim('d_review'));
    expect(
      (claim.xpAwarded, claim.challenge.status),
      (60, ChallengeStatus.claimed),
    );

    final photo = await repo.logProgress('w_photos', PhotoProof(_photo));
    expect(api.requests.last.data, isA<FormData>());
    expect((api.requests.last.data as FormData).files.single.key, 'photo');
    expect(_err(photo), ErrorCodes.challengeNotStarted);

    expect(_err(await repo.getChallenge('gone')), ErrorCodes.challengeNotFound);
  });

  test('view model: bad proof never reaches the server', () async {
    final container = ProviderContainer(
      overrides: [
        challengesDataSourceProvider.overrideWithValue(
          ChallengesMockDataSource(delay: Duration.zero),
        ),
      ],
    );
    addTearDown(container.dispose);
    final sub = container.listen(challengeProvider('d_review'), (_, _) {});
    await container.read(challengeProvider('d_review').future);
    final vm = container.read(challengeProvider('d_review').notifier);

    expect(await vm.start(), isNull);
    expect(await vm.log(const ReviewProof('short')), 'TOO_SHORT');
    expect(sub.read().value!.progress, 0);
    expect(await vm.log(const ReviewProof(_goodReview)), isNull);
    expect(sub.read().value!.status, ChallengeStatus.completed);
    expect(await vm.claim(), isNull);
    expect(vm.lastAward, 60);
    expect(await vm.claim(), ErrorCodes.alreadyClaimed);
  });

  testWidgets('"+" > Discovery Quests: start, log a review, claim', (
    tester,
  ) async {
    final (_, router) = await _signedIn(tester);
    await tester.tap(find.bySemanticsLabel('Open discoveries'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discovery Quests'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/quests');
    expect(find.byType(ChallengesScreen), findsOneWidget);
    expect(find.text('One clear step. A rewarding discovery.'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Rewards claimed: 1/6')),
      findsOneWidget,
    );

    // Weekly tab shows only the weekly ones.
    await tester.tap(find.text('Weekly'));
    await tester.pumpAndSettle();
    expect(find.text('Three places in one week'), findsOneWidget);
    expect(find.text('A photo of Aswan'), findsNothing);
    await tester.tap(find.text('Daily'));
    await tester.pumpAndSettle();

    final review = find.text('A review that helps explorers');
    await _scrollIn<ChallengesScreen>(tester, review);
    final card = find.ancestor(
      of: review,
      matching: find.byType(ChallengeCard),
    );
    await tester.tap(
      find.descendant(of: card, matching: find.text('Start challenge')).first,
    );
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/quests/d_review');
    expect(find.text('DAILY MISSION'), findsOneWidget);
    expect(find.text('0/1'), findsOneWidget);

    await _scrollIn<ChallengeScreen>(tester, find.text('Start challenge'));
    await tester.tap(_in<ChallengeScreen>(find.text('Start challenge')));
    await tester.pumpAndSettle();
    expect(find.text('Write your review'), findsOneWidget);

    // Too short: shown under the field, nothing logged.
    await _scrollIn<ChallengeScreen>(tester, find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'Nice');
    await _scrollIn<ChallengeScreen>(tester, find.text('Log progress'));
    await tester.tap(find.text('Log progress'));
    await tester.pumpAndSettle();
    expect(find.text('Write at least 20 characters.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), _goodReview);
    await tester.pumpAndSettle();
    expect(find.text('Write at least 20 characters.'), findsNothing);
    await _scrollIn<ChallengeScreen>(tester, find.text('Log progress'));
    await tester.tap(find.text('Log progress'));
    await tester.pumpAndSettle();

    expect(find.text('CHALLENGE COMPLETED'), findsOneWidget);
    await _scrollIn<ChallengeScreen>(tester, find.text('Claim reward'));
    await tester.tap(find.text('Claim reward'));
    await tester.pumpAndSettle();
    expect(find.text('Reward claimed'), findsOneWidget);

    await _scrollIn<ChallengeScreen>(tester, find.text('All challenges'));
    await tester.tap(find.text('All challenges'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/quests');
    await _scrollIn<ChallengesScreen>(
      tester,
      find.text('One clear step. A rewarding discovery.'),
      delta: -200,
    );
    expect(
      find.bySemanticsLabel(RegExp('Rewards claimed: 2/6, 100 XP')),
      findsOneWidget,
    );
  });

  testWidgets('a visit needs a place from the list', (tester) async {
    final (_, router) = await _signedIn(tester);
    unawaited(router.push('/quests/w_visits'));
    await tester.pumpAndSettle();
    expect(find.text('WEEKLY MISSION'), findsOneWidget);
    await _scrollIn<ChallengeScreen>(tester, find.text('Start challenge'));
    await tester.tap(_in<ChallengeScreen>(find.text('Start challenge')));
    await tester.pumpAndSettle();

    await _scrollIn<ChallengeScreen>(tester, find.text('Log progress'));
    await tester.tap(find.text('Log progress'));
    await tester.pumpAndSettle();
    expect(find.text('This is required.'), findsOneWidget);

    await _scrollIn<ChallengeScreen>(tester, find.text('Philae Temple'));
    await tester.tap(find.text('Philae Temple'));
    await tester.pumpAndSettle();
    await _scrollIn<ChallengeScreen>(tester, find.text('Log progress'));
    await tester.tap(find.text('Log progress'));
    await tester.pumpAndSettle();
    await _scrollIn<ChallengeScreen>(tester, find.text('1/3'), delta: -200);
    expect(find.text('1/3'), findsOneWidget);
  });

  testWidgets('Arabic: right to left, Arabic letters', (tester) async {
    final (container, router) = await _signedIn(tester);
    container.read(localeProvider.notifier).setLocale(LocaleController.arabic);
    unawaited(router.push('/quests'));
    await tester.pumpAndSettle();
    expect(find.text('تحديات اليوم والأسبوع'), findsOneWidget);
    expect(find.text('صورة من أسوان'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(ChallengesScreen))),
      TextDirection.rtl,
    );
  });
}
