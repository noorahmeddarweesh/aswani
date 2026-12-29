import 'package:go_router/go_router.dart';

import '../../core/router/app_page.dart';
import 'presentation/screens/team_create_screen.dart';
import 'presentation/screens/team_detail_screen.dart';
import 'presentation/screens/team_find_screen.dart';
import 'presentation/screens/team_hub_screen.dart';
import 'presentation/screens/team_invite_screen.dart';
import 'presentation/screens/team_achievement_screen.dart';
import 'presentation/screens/team_quest_picker_screen.dart';
import 'presentation/screens/team_quest_screen.dart';

abstract final class TeamRoutes {
  static const String hub = '/team';
  static const String create = '/team/create';
  static const String find = '/team/find';

  static String detail(String id) => '/team/${Uri.encodeComponent(id)}';
  static String invite(String id) => '${detail(id)}/invite';
  static String quests(String id) => '${detail(id)}/quests';
  static String quest(String id) => '${detail(id)}/quest';
  static String achievement(String id) => '${detail(id)}/achievement';
}

/// Team pages keep the bottom navigation bar.
final List<RouteBase> teamNavRoutes = [
  GoRoute(
    path: TeamRoutes.hub,
    pageBuilder: (_, state) => appPage(state, const TeamHubScreen()),
  ),
  GoRoute(
    path: TeamRoutes.create,
    pageBuilder: (_, state) => appPage(state, const TeamCreateScreen()),
  ),
  GoRoute(
    path: TeamRoutes.find,
    pageBuilder: (_, state) => appPage(state, const TeamFindScreen()),
  ),
  GoRoute(
    path: '/team/:id',
    pageBuilder: (_, state) =>
        appPage(state, TeamDetailScreen(teamId: state.pathParameters['id']!)),
    routes: [
      GoRoute(
        path: 'invite',
        pageBuilder: (_, state) => appPage(
          state,
          TeamInviteScreen(teamId: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: 'quests',
        pageBuilder: (_, state) => appPage(
          state,
          TeamQuestPickerScreen(teamId: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: 'quest',
        pageBuilder: (_, state) => appPage(
          state,
          TeamQuestScreen(teamId: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: 'achievement',
        pageBuilder: (_, state) => appPage(
          state,
          TeamAchievementScreen(
            teamId: state.pathParameters['id']!,
            extra: state.extra,
          ),
        ),
      ),
    ],
  ),
];
