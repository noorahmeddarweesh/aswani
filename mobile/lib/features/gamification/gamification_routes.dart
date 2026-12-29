import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/router/app_page.dart';
import '../../shared/extensions/context_x.dart';
import '../../shared/widgets/coming_soon_screen.dart';
import '../challenges/challenges_routes.dart';
import '../hidden_gems/hidden_gems_routes.dart';
import '../leaderboard/leaderboard_routes.dart';
import '../local_hero/local_hero_routes.dart';
import '../passport/passport_routes.dart';
import '../quiz/quiz_routes.dart';
import '../rewards/rewards_routes.dart';
import '../team_exploration/team_routes.dart';
import '../travel_diary/travel_diary_routes.dart';

// Owner: Noor (Gamification). Only this file registers gamification routes.

/// The nine entries of "Your next discovery" (the "+" button), in grid
/// order. [gold] marks the middle column, drawn with a gold tile.
enum DiscoveryItem {
  passport(LucideIcons.award),
  quests(LucideIcons.target, gold: true),
  hiddenGems(LucideIcons.sparkles),
  travelDiary(LucideIcons.camera),
  quiz(LucideIcons.landmark, gold: true),
  team(LucideIcons.users),
  localHero(LucideIcons.shieldCheck),
  leaderboard(LucideIcons.trophy, gold: true),
  rewards(LucideIcons.gift);

  const DiscoveryItem(this.icon, {this.gold = false});

  final IconData icon;
  final bool gold;

  String label(AppLocalizations l10n) => switch (this) {
    passport => l10n.discoveryPassport,
    quests => l10n.discoveryQuests,
    hiddenGems => l10n.discoveryHiddenGems,
    travelDiary => l10n.discoveryTravelDiary,
    quiz => l10n.discoveryQuiz,
    team => l10n.discoveryTeam,
    localHero => l10n.discoveryLocalHero,
    leaderboard => l10n.discoveryLeaderboard,
    rewards => l10n.discoveryRewards,
  };

  /// Where the entry leads. Entries without a built screen yet show
  /// "Coming soon".
  String get route => switch (this) {
    quiz => QuizRoutes.hub,
    quests => ChallengesRoutes.list,
    passport => PassportRoutes.home,
    hiddenGems => HiddenGemsRoutes.hub,
    travelDiary => TravelDiaryRoutes.diary,
    leaderboard => LeaderboardRoutes.board,
    team => TeamRoutes.hub,
    localHero => LocalHeroRoutes.hub,
    rewards => RewardsRoutes.store,
  };
}

abstract final class GamificationRoutes {
  static String soon(DiscoveryItem item) => '/discover/soon/${item.name}';
}

/// Discovery pages. They keep the bottom bar (see `MainNavPage`).
final List<RouteBase> gamificationNavRoutes = [
  GoRoute(
    path: '/discover/soon/:item',
    pageBuilder: (context, state) {
      final item = DiscoveryItem.values
          .where((i) => i.name == state.pathParameters['item'])
          .firstOrNull;
      return appPage(
        state,
        ComingSoonScreen(
          title: item?.label(context.l10n) ?? context.l10n.discoveryTitle,
          icon: item?.icon ?? LucideIcons.sparkles,
        ),
      );
    },
  ),
];
