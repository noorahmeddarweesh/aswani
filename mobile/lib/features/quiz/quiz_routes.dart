import 'package:go_router/go_router.dart';

import '../../core/router/app_page.dart';
import 'presentation/screens/quiz_all_screen.dart';
import 'presentation/screens/quiz_hub_screen.dart';
import 'presentation/screens/quiz_intro_screen.dart';
import 'presentation/screens/quiz_play_screen.dart';

// Owner: Noor (Aswan Quiz). Only this file registers quiz routes.

abstract final class QuizRoutes {
  /// "+" > Aswan Quiz.
  static const String hub = '/quiz';
  static const String all = '/quiz/all';
  static String intro(String id) => '/quiz/$id';
  static String play(String id) => '/quiz/$id/play';
}

/// Quiz pages keep the bottom bar (see `MainNavPage`).
final List<RouteBase> quizNavRoutes = [
  GoRoute(
    path: QuizRoutes.hub,
    pageBuilder: (_, state) => appPage(state, const QuizHubScreen()),
    routes: [
      // Before ":id", so "all" is never read as a quiz id.
      GoRoute(
        path: 'all',
        pageBuilder: (_, state) => appPage(state, const QuizAllScreen()),
      ),
      GoRoute(
        path: ':id',
        pageBuilder: (_, state) => appPage(
          state,
          QuizIntroScreen(quizId: state.pathParameters['id']!),
        ),
        routes: [
          GoRoute(
            path: 'play',
            pageBuilder: (_, state) => appPage(
              state,
              QuizPlayScreen(quizId: state.pathParameters['id']!),
            ),
          ),
        ],
      ),
    ],
  ),
];
