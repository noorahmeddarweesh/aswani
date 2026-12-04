import 'package:go_router/go_router.dart';

import '../../core/router/app_page.dart';
import 'presentation/screens/memory_form_screen.dart';
import 'presentation/screens/memory_screen.dart';
import 'presentation/screens/travel_diary_screen.dart';

// Owner: Noor (Travel Diary). Only this file registers diary routes.

abstract final class TravelDiaryRoutes {
  /// "+" > Travel Diary.
  static const String diary = '/diary';
  static const String create = '/diary/new';
  static String memory(String id) => '/diary/$id';
  static String edit(String id) => '/diary/$id/edit';
}

/// Diary pages keep the bottom bar (see `MainNavPage`).
final List<RouteBase> travelDiaryNavRoutes = [
  GoRoute(
    path: TravelDiaryRoutes.diary,
    pageBuilder: (_, state) => appPage(state, const TravelDiaryScreen()),
    routes: [
      GoRoute(
        path: 'new',
        pageBuilder: (_, state) => appPage(state, const MemoryFormScreen()),
      ),
      GoRoute(
        path: ':id',
        pageBuilder: (_, state) =>
            appPage(state, MemoryScreen(memoryId: state.pathParameters['id']!)),
        routes: [
          GoRoute(
            path: 'edit',
            pageBuilder: (_, state) => appPage(
              state,
              MemoryFormScreen(memoryId: state.pathParameters['id']),
            ),
          ),
        ],
      ),
    ],
  ),
];
