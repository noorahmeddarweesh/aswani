import 'package:go_router/go_router.dart';

import '../../core/router/app_page.dart';
import 'presentation/screens/reward_detail_screen.dart';
import 'presentation/screens/reward_ready_screen.dart';
import 'presentation/screens/reward_review_screen.dart';
import 'presentation/screens/rewards_mine_screen.dart';
import 'presentation/screens/rewards_store_screen.dart';

abstract final class RewardsRoutes {
  static const String store = '/rewards';
  static String detail(String id) => '/rewards/item/${Uri.encodeComponent(id)}';
  static String review(String id) => '${detail(id)}/review';
  static const String ready = '/rewards/ready';
  static const String mine = '/rewards/mine';
}

final List<RouteBase> rewardsNavRoutes = [
  GoRoute(
    path: RewardsRoutes.store,
    pageBuilder: (_, state) => appPage(state, const RewardsStoreScreen()),
  ),
  GoRoute(
    path: '/rewards/item/:id',
    pageBuilder: (_, state) => appPage(
      state,
      RewardDetailScreen(rewardId: state.pathParameters['id']!),
    ),
    routes: [
      GoRoute(
        path: 'review',
        pageBuilder: (_, state) => appPage(
          state,
          RewardReviewScreen(rewardId: state.pathParameters['id']!),
        ),
      ),
    ],
  ),
  GoRoute(
    path: RewardsRoutes.ready,
    pageBuilder: (_, state) =>
        appPage(state, RewardReadyScreen(extra: state.extra)),
  ),
  GoRoute(
    path: RewardsRoutes.mine,
    pageBuilder: (_, state) => appPage(state, const RewardsMineScreen()),
  ),
];
