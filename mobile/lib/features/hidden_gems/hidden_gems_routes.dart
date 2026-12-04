import 'package:go_router/go_router.dart';

import '../../core/router/app_page.dart';
import 'presentation/screens/gem_clues_screen.dart';
import 'presentation/screens/gem_screen.dart';
import 'presentation/screens/gems_list_screen.dart';
import 'presentation/screens/hidden_gems_screen.dart';

// Owner: Noor (Hidden Gems). Only this file registers hidden gem routes.

abstract final class HiddenGemsRoutes {
  /// "+" > Hidden Gems.
  static const String hub = '/gems';
  static const String all = '/gems/all';

  /// The teaser while hunting, the gem once its destination is revealed.
  static String gem(String id) => '/gems/$id';
  static String clues(String id) => '/gems/$id/clues';
}

/// Hidden Gems pages keep the bottom bar (see `MainNavPage`).
final List<RouteBase> hiddenGemsNavRoutes = [
  GoRoute(
    path: HiddenGemsRoutes.hub,
    pageBuilder: (_, state) => appPage(state, const HiddenGemsScreen()),
    routes: [
      GoRoute(
        path: 'all',
        pageBuilder: (_, state) => appPage(state, const GemsListScreen()),
      ),
      GoRoute(
        path: ':id',
        pageBuilder: (_, state) =>
            appPage(state, GemScreen(gemId: state.pathParameters['id']!)),
        routes: [
          GoRoute(
            path: 'clues',
            pageBuilder: (_, state) => appPage(
              state,
              GemCluesScreen(gemId: state.pathParameters['id']!),
            ),
          ),
        ],
      ),
    ],
  ),
];
