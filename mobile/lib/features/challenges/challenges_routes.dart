import 'package:go_router/go_router.dart';

import '../../core/router/app_page.dart';
import 'presentation/screens/challenge_screen.dart';
import 'presentation/screens/challenges_screen.dart';

// Owner: Noor (Discovery Quests). Only this file registers challenge routes.

abstract final class ChallengesRoutes {
  /// "+" > Discovery Quests.
  static const String list = '/quests';
  static String challenge(String id) => '/quests/$id';
}

/// Challenge pages keep the bottom bar (see `MainNavPage`).
final List<RouteBase> challengesNavRoutes = [
  GoRoute(
    path: ChallengesRoutes.list,
    pageBuilder: (_, state) => appPage(state, const ChallengesScreen()),
    routes: [
      GoRoute(
        path: ':id',
        pageBuilder: (_, state) => appPage(
          state,
          ChallengeScreen(challengeId: state.pathParameters['id']!),
        ),
      ),
    ],
  ),
];
