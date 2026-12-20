import 'dart:async';

import 'package:aswani/core/router/app_router.dart';
import 'package:aswani/core/session/session_controller.dart';
import 'package:aswani/features/challenges/presentation/screens/challenge_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  // The bar's Scaffold and the page's Scaffold both made room for the
  // keyboard, so a page with a field shrank to a sliver while typing.
  testWidgets('the keyboard takes its height once, not twice', (tester) async {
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
    unawaited(router.push('/quests/d_review'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Start challenge'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Start challenge').last);
    await tester.pumpAndSettle();

    // A 300 px keyboard on an 844 px phone.
    tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 3);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();

    final page = tester.getRect(
      find
          .descendant(
            of: find.byType(ChallengeScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    // 844 - 300 keyboard - top bar: well over half the space left is page.
    expect(page.height, greaterThan(300));
    expect(page.bottom, lessThanOrEqualTo(844 - 300 + 1));
  });
}
