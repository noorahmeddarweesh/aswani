import 'package:go_router/go_router.dart';

import '../../core/router/app_page.dart';
import 'presentation/screens/local_hero_screens.dart';

// Owner: Noor (Local Hero). Only this file registers local hero routes.

abstract final class LocalHeroRoutes {
  /// "+" > Local Hero.
  static const String hub = '/local-hero';
  static const String journey = '/local-hero/journey';
  static const String milestones = '/local-hero/milestones';
  static const String expert = '/local-hero/expert';
}

/// Local Hero pages keep the bottom bar (see `MainNavPage`).
final List<RouteBase> localHeroNavRoutes = [
  GoRoute(
    path: LocalHeroRoutes.hub,
    pageBuilder: (_, state) => appPage(state, const LocalHeroScreen()),
    routes: [
      GoRoute(
        path: 'journey',
        pageBuilder: (_, state) => appPage(state, const HeroJourneyScreen()),
      ),
      GoRoute(
        path: 'milestones',
        pageBuilder: (_, state) => appPage(state, const HeroMilestonesScreen()),
      ),
      GoRoute(
        path: 'expert',
        pageBuilder: (_, state) => appPage(state, const LocalExpertScreen()),
      ),
    ],
  ),
];
