import 'package:aswani/core/router/app_router.dart';
import 'package:aswani/core/session/session_controller.dart';
import 'package:aswani/features/home/presentation/screens/home_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('Home > Report a place: pick a place, then its report steps', (
    tester,
  ) async {
    final container = await pumpApp(tester);
    container
        .read(sessionProvider.notifier)
        .signedIn(
          const Session(
            userId: 'u_1',
            displayName: 'Laila',
            hasPreferences: true,
          ),
        );
    await tester.pumpAndSettle();
    final router = container.read(appRouterProvider)..go('/home');
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Report a place'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(HomeScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.drag(
      find
          .descendant(
            of: find.byType(HomeScreen),
            matching: find.byType(Scrollable),
          )
          .first,
      const Offset(0, -150),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Report a place'));
    await tester.pumpAndSettle();
    expect(find.text('Which place needs an update?'), findsOneWidget);

    final firstPlace = find
        .descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(ListTile),
        )
        .first;
    await tester.tap(firstPlace);
    await tester.pumpAndSettle();
    expect(
      router.state.matchedLocation,
      matches(RegExp(r'^/places/.+/report$')),
    );
  });
}
