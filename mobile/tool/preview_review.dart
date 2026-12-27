// Run with flutter test --no-pub tool/preview_review.dart from mobile.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:aswani/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aswani/core/config/app_settings.dart';
import 'package:aswani/core/router/app_router.dart';
import 'package:aswani/core/session/session_controller.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/pump_app.dart';

void main() {
  testWidgets('render local phone previews', (tester) async {
    await tester.runAsync(() async {
      final fonts =
          jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
      for (final item in fonts) {
        final loader = FontLoader(item['family'] as String);
        for (final font in item['fonts'] as List) {
          loader.addFont(rootBundle.load(font['asset'] as String));
        }
        await loader.load();
      }
    });
    final container = await pumpApp(tester);
    final capture = GlobalKey();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RepaintBoundary(key: capture, child: const AswaniApp()),
      ),
    );
    await tester.pumpAndSettle();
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
    final router = container.read(appRouterProvider);
    for (final route in ['/home', '/profile/settings']) {
      router.go(route);
      await tester.pumpAndSettle();
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        container.read(themeModeProvider.notifier).setMode(mode);
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 500));
        });
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          final boundary =
              capture.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 1.5);
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          final dir = Directory('../review')..createSync(recursive: true);
          final name = route.split('/').last;
          await File('${dir.path}/$name-${mode.name}.png')
              .writeAsBytes(data!.buffer.asUint8List());
          image.dispose();
        });
      }
    }
  });
}
