import 'package:go_router/go_router.dart';

import '../../core/router/app_page.dart';
import 'domain/entities/passport.dart';
import 'presentation/screens/passport_achievements_screen.dart';
import 'presentation/screens/passport_collection_screen.dart';
import 'presentation/screens/passport_screen.dart';
import 'presentation/screens/stamp_screen.dart';

// Owner: Noor (SYENU Passport). Only this file registers passport routes.

abstract final class PassportRoutes {
  /// "+" > SYENU Passport.
  static const String home = '/passport';

  /// The Digital Passport: stamps by collection, or the achievements tab.
  static String collection({
    StampCategory? category,
    bool achievements = false,
  }) => Uri(
    path: '/passport/collection',
    queryParameters: {
      if (category != null) 'category': category.wire,
      if (achievements) 'tab': 'achievements',
    },
  ).toString().replaceFirst(RegExp(r'\?$'), '');

  static String stamp(String id) => '/passport/stamps/$id';

  /// Explorer Achievements (the trophy button).
  static const String achievements = '/passport/achievements';
}

/// Passport pages keep the bottom bar (see `MainNavPage`).
final List<RouteBase> passportNavRoutes = [
  GoRoute(
    path: PassportRoutes.home,
    pageBuilder: (_, state) => appPage(state, const PassportScreen()),
    routes: [
      GoRoute(
        path: 'collection',
        pageBuilder: (_, state) {
          final q = state.uri.queryParameters;
          return appPage(
            state,
            PassportCollectionScreen(
              category: q['category'] == null
                  ? StampCategory.temples
                  : StampCategory.fromWire(q['category']),
              showAchievements: q['tab'] == 'achievements',
            ),
          );
        },
      ),
      GoRoute(
        path: 'achievements',
        pageBuilder: (_, state) =>
            appPage(state, const PassportAchievementsScreen()),
      ),
      GoRoute(
        path: 'stamps/:id',
        pageBuilder: (_, state) =>
            appPage(state, StampScreen(stampId: state.pathParameters['id']!)),
      ),
    ],
  ),
];
