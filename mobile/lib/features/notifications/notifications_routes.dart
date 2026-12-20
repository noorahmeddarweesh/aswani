import 'package:go_router/go_router.dart';

import '../../core/router/app_page.dart';
import 'presentation/screens/notifications_screen.dart';

// Owner: Noor. Only this file registers notification routes.

abstract final class NotificationsRoutes {
  /// Home > bell.
  static const String list = '/notifications';
}

/// The list keeps the bottom bar (see `MainNavPage`).
final List<RouteBase> notificationsNavRoutes = [
  GoRoute(
    path: NotificationsRoutes.list,
    pageBuilder: (_, state) => appPage(state, const NotificationsScreen()),
  ),
];
