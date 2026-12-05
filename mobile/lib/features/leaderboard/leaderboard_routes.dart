import 'package:go_router/go_router.dart';

import '../../core/router/app_page.dart';
import 'domain/entities/leaderboard.dart';
import 'presentation/screens/leader_screen.dart';
import 'presentation/screens/leaderboard_screen.dart';

// Owner: Noor (Leaderboard). Only this file registers leaderboard routes.

abstract final class LeaderboardRoutes {
  /// "+" > Leaderboard.
  static const String board = '/leaderboard';

  static String entry(LeaderBoard board, String id, LeaderPeriod period) =>
      '/leaderboard/${board.wire}/$id?period=${period.wire}';
}

/// Leaderboard pages keep the bottom bar (see `MainNavPage`).
final List<RouteBase> leaderboardNavRoutes = [
  GoRoute(
    path: LeaderboardRoutes.board,
    pageBuilder: (_, state) => appPage(state, const LeaderboardScreen()),
    routes: [
      GoRoute(
        path: ':board/:id',
        pageBuilder: (_, state) => appPage(
          state,
          LeaderScreen(
            board: LeaderBoard.fromWire(state.pathParameters['board']),
            id: state.pathParameters['id']!,
            period: LeaderPeriod.fromWire(state.uri.queryParameters['period']),
          ),
        ),
      ),
    ],
  ),
];
