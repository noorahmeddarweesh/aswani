import 'package:aswani/core/result/result.dart';
import 'package:aswani/core/router/app_router.dart';
import 'package:aswani/core/session/session_controller.dart';
import 'package:aswani/features/local_hero/data/datasources/local_hero_mock_datasource.dart';
import 'package:aswani/features/local_hero/data/datasources/local_hero_remote_datasource.dart';
import 'package:aswani/features/local_hero/data/repositories/local_hero_repository_impl.dart';
import 'package:aswani/features/local_hero/domain/entities/local_hero.dart';
import 'package:aswani/features/local_hero/presentation/screens/local_hero_screens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/pump_app.dart';

T _ok<T>(Result<T> r) => (r as Success<T>).value;

void main() {
  test('levels: current, next, points to go, progress', () async {
    final h = _ok(
      await LocalHeroRepositoryImpl(
        LocalHeroMockDataSource(delay: Duration.zero),
      ).getJourney(),
    );
    expect(h.points, 85);
    expect(h.current!.id, 'helping_hand');
    expect((h.next!.id, h.toNext), ('local_expert', 165));
    expect(h.progress, closeTo(35 / 200, 0.001));

    const top = LocalHero(
      points: 600,
      acceptedContributions: 9,
      helpfulPhotoSets: 4,
      milestones: [
        HeroMilestone(id: 'a', titleEn: 'A', titleAr: 'A', points: 0),
        HeroMilestone(id: 'b', titleEn: 'B', titleAr: 'B', points: 500),
      ],
    );
    expect((top.next, top.toNext, top.progress), (null, 0, 1.0));
  });

  test('remote: GET /local-hero, milestones sorted', () async {
    final api = FakeApi(
      (r) => reply(200, {
        'data': {
          'points': 60,
          'accepted_contributions': 1,
          'helpful_photo_sets': 0,
          'milestones': [
            {'id': 'x', 'title_en': 'X', 'title_ar': 'X', 'points': 250},
            {'id': 'n', 'title_en': 'N', 'title_ar': 'N', 'points': 0},
          ],
        },
      }),
    );
    final h = _ok(
      await LocalHeroRepositoryImpl(LocalHeroRemoteDataSource(api.client()))
          .getJourney(),
    );
    expect(api.requests.single.path, '/local-hero');
    expect(h.milestones.map((m) => m.id), ['n', 'x']);
  });

  testWidgets('"+" > Local Hero > My community journey > milestones', (
    tester,
  ) async {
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
    await tester.tap(find.bySemanticsLabel('Open discoveries'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Local Hero'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/local-hero');
    expect(find.text('Become a local hero.'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('My community journey'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(LocalHeroScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('My community journey'));
    await tester.pumpAndSettle();
    expect(find.text('Laila Hassan'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        RegExp('85 Reputation Points, 165 reputation points to Local Expert'),
      ),
      findsOneWidget,
    );
    final journey = find
        .descendant(
          of: find.byType(HeroJourneyScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.bySemanticsLabel('Accepted contributions: 2'),
      200,
      scrollable: journey,
    );
    expect(find.bySemanticsLabel('Helpful photo sets: 1'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Reputation progress'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(HeroJourneyScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('Reputation progress'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/local-hero/milestones');
    expect(find.text('Trust, one contribution at a time.'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Reputation progress: 85 of 250 points'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Newcomer, 0 Reputation Points'), findsOne);
    expect(
      find.bySemanticsLabel('Local Expert, 250 Reputation Points, Locked'),
      findsOneWidget,
    );
    final milestones = find
        .descendant(
          of: find.byType(HeroMilestonesScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('View contribution history'),
      200,
      scrollable: milestones,
    );
    await tester.tap(find.text('View contribution history'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/contribute/mine');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Local Expert milestone'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(HeroJourneyScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('Local Expert milestone'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/local-hero/expert');
    expect(
      find.textContaining('Locked milestone: 85 of 250 Reputation Points.'),
      findsOneWidget,
    );
    // Sharing has no platform service in tests; the tap must not fail.
    await tester.tap(find.text('Share my progress'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Keep contributing'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/contribute');
  });
}
