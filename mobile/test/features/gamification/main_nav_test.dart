import 'dart:async';

import 'package:aswani/core/config/app_settings.dart';
import 'package:aswani/core/router/app_router.dart';
import 'package:aswani/core/session/session_controller.dart';
import 'package:aswani/features/home/presentation/screens/home_screen.dart';
import 'package:aswani/features/home/presentation/widgets/home_cards.dart';
import 'package:aswani/shared/widgets/app_shell.dart';
import 'package:aswani/shared/widgets/brand_logo.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

Future<(ProviderContainer, GoRouter)> _home(
  WidgetTester tester, {
  Duration chatDelay = Duration.zero,
}) async {
  final container = await pumpApp(
    tester,
    mocks: fastMocks(chatDelay: chatDelay),
  );
  container
      .read(sessionProvider.notifier)
      .signedIn(
        const Session(
          userId: 'u_1',
          displayName: 'Laila Hassan',
          hasPreferences: true,
        ),
      );
  await tester.pumpAndSettle();
  final router = container.read(appRouterProvider)..go('/home');
  await tester.pumpAndSettle();
  return (container, router);
}

Finder _tab(String label) => find.bySemanticsLabel(label);

void main() {
  testWidgets('chat sits above the keyboard and a tap outside dismisses it', (
    tester,
  ) async {
    final (_, router) = await _home(tester);
    router.go('/ai');
    await tester.pumpAndSettle();
    unawaited(router.push<void>('/ai/chat'));
    await tester.pumpAndSettle();
    final field = find.byType(TextField);
    await tester.enterText(field, 'ازاي اروح');
    final ratio = tester.view.devicePixelRatio;
    tester.view.viewInsets = FakeViewPadding(bottom: 330 * ratio);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).textDirection, TextDirection.rtl);
    final keyboardTop = tester.view.physicalSize.height / ratio - 330;
    expect(
      keyboardTop - tester.getBottomLeft(field).dy,
      inInclusiveRange(0, 12),
    );
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.tapAt(const Offset(100, 200));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
    expect(tester.widget<TextField>(field).controller!.text, 'ازاي اروح');
  });

  testWidgets('chat shows pending messages and preserves a new draft', (
    tester,
  ) async {
    const delay = Duration(seconds: 10);
    final (_, router) = await _home(tester, chatDelay: delay);
    router.go('/ai');
    await tester.pumpAndSettle();
    final field = find.byType(TextField);
    await tester.enterText(field, 'First question');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(find.text('First question'), findsOneWidget);
    expect(find.text('Thinking...'), findsOneWidget);
    expect(tester.testTextInput.isVisible, isFalse);
    await tester.pump(delay);
    await tester.pumpAndSettle();

    await tester.enterText(field, 'Second question');
    await tester.pump();
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    expect(tester.testTextInput.isVisible, isFalse);
    expect(find.text('Second question'), findsOneWidget);
    expect(find.text('Thinking...'), findsOneWidget);
    await tester.enterText(field, 'Next draft');
    await tester.pump(delay);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, 'Next draft');
    expect(find.text('Second question'), findsOneWidget);
    expect(find.text('Thinking...'), findsNothing);

    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    expect(tester.testTextInput.isVisible, isFalse);
    await tester.pump(delay);
    await tester.pumpAndSettle();
    router.pop();
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
  });

  testWidgets('Home opens Smart Syenu and history suggestions', (tester) async {
    await _home(tester);
    final card = find.byType(SmartSyenuHomeCard);
    await tester.ensureVisible(card);
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(find.text('Smart Syenu'), findsWidgets);
    final interest = find.text('History & heritage');
    await tester.ensureVisible(interest);
    await tester.tap(interest);
    await tester.pumpAndSettle();
    expect(find.text('Suggestions'), findsOneWidget);
    final search = find.byType(TextField);
    await tester.enterText(search, 'no match');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('No suggestions for this interest yet.'), findsOneWidget);
    await tester.enterText(search, 'Philae');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('Philae Temple'), findsOneWidget);
  });

  testWidgets('bar: Home, Explore, +, Community, Profile', (tester) async {
    await _home(tester);
    for (final label in ['Home', 'Explore', 'Community', 'Profile']) {
      expect(_tab(label), findsWidgets, reason: label);
    }
    expect(find.bySemanticsLabel('Open discoveries'), findsOneWidget);
    // Culture and Local guides are not tabs any more.
    expect(find.byTooltip('Culture'), findsNothing);
  });

  testWidgets('"+" opens the nine discoveries; x, the page and back close', (
    tester,
  ) async {
    final (container, _) = await _home(tester);
    await tester.tap(find.bySemanticsLabel('Open discoveries'));
    await tester.pumpAndSettle();
    expect(find.text('Your next discovery'), findsOneWidget);
    for (final label in [
      'Passport',
      'Discovery Quests',
      'Hidden Gems',
      'Travel Diary',
      'Aswan Quiz',
      'Team Exploration',
      'Local Hero',
      'Leaderboard',
      'Rewards Store',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }

    // The "+" turned into "x".
    await tester.tap(find.bySemanticsLabel('Close discoveries').first);
    await tester.pumpAndSettle();
    expect(container.read(discoveryMenuOpenProvider), isFalse);
    expect(find.text('Your next discovery'), findsNothing);

    // Tapping the blurred page closes it too.
    await tester.tap(find.bySemanticsLabel('Open discoveries'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(195, 120));
    await tester.pumpAndSettle();
    expect(container.read(discoveryMenuOpenProvider), isFalse);

    // And the system back button.
    await tester.tap(find.bySemanticsLabel('Open discoveries'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(container.read(discoveryMenuOpenProvider), isFalse);
  });

  testWidgets('a discovery without its screen yet says "Coming soon", '
      'keeps the bar, and Home brings you back', (tester) async {
    final (_, router) = await _home(tester);
    await tester.tap(find.bySemanticsLabel('Open discoveries'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rewards Store'));
    await tester.pumpAndSettle();

    expect(router.state.matchedLocation, '/discover/soon/rewards');
    expect(find.text('Rewards Store'), findsOneWidget);
    expect(find.text('Coming soon'), findsOneWidget);
    expect(find.bySemanticsLabel('Open discoveries'), findsOneWidget);

    await tester.tap(_tab('Home').first);
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/home');
  });

  testWidgets('Home: SYENU logo, Culture and Local guides open with the bar '
      'and go back', (tester) async {
    final (_, router) = await _home(tester);
    expect(find.byType(BrandLogo), findsOneWidget);
    // Read first in the header, before the greeting.
    expect(find.bySemanticsLabel(RegExp(r'^SYENU\n')), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Culture'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/culture');
    expect(find.bySemanticsLabel('Open discoveries'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/home');

    await tester.tap(find.widgetWithText(OutlinedButton, 'Local guides'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/guides');
    expect(find.bySemanticsLabel('Open discoveries'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/home');
  });

  testWidgets('Home: Explore & play opens the discoveries; the avatar opens '
      'the Profile tab', (tester) async {
    final (container, router) = await _home(tester);
    final list = find
        .descendant(
          of: find.byType(HomeScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Start exploring'),
      300,
      scrollable: list,
    );
    await tester.ensureVisible(find.text('Start exploring'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start exploring'));
    await tester.pumpAndSettle();
    expect(container.read(discoveryMenuOpenProvider), isTrue);
    await tester.tap(find.bySemanticsLabel('Close discoveries').first);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byTooltip('Profile'),
      -300,
      scrollable: list,
    );
    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/profile');
  });

  testWidgets('Arabic: the menu reads right to left', (tester) async {
    final (container, _) = await _home(tester);
    container.read(localeProvider.notifier).setLocale(LocaleController.arabic);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('افتح الاكتشافات'));
    await tester.pumpAndSettle();
    expect(find.text('اكتشافك القادم'), findsOneWidget);
    expect(find.text('اختبار أسوان'), findsOneWidget);
  });
}
