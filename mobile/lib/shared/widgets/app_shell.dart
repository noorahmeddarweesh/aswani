import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/responsive/window_size.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../extensions/context_x.dart';
import 'motion.dart';

/// Positions of the four tabs, in bar order. The "+" button in the middle
/// of the bar is not a tab: it opens the discovery menu.
abstract final class AppTabs {
  static const int home = 0;
  static const int explore = 1;
  static const int community = 2;
  static const int profile = 3;

  /// Where each tab starts, by index.
  static const List<String> paths = [
    AppRoutes.home,
    AppRoutes.explore,
    AppRoutes.community,
    AppRoutes.profile,
  ];
}

/// Tapping the tab you are already on: the tab's screen scrolls back to
/// the top, as in Instagram. Holds the tab and a counter so every tap is
/// a new event.
class TabReselect extends Notifier<(int, int)> {
  @override
  (int, int) build() => (-1, 0);

  void tap(int index) => state = (index, state.$2 + 1);
}

final tabReselectProvider = NotifierProvider<TabReselect, (int, int)>(
  TabReselect.new,
);

/// Whether the "Your next discovery" menu (the "+" button) is open.
class DiscoveryMenuOpen extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
  void close() => state = false;
}

final discoveryMenuOpenProvider = NotifierProvider<DiscoveryMenuOpen, bool>(
  DiscoveryMenuOpen.new,
);

/// The four main tabs inside the tab shell.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell, this.menu});

  final StatefulNavigationShell navigationShell;

  /// Drawn over the page when the "+" button is pressed.
  final Widget? menu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MainNavFrame(
      currentIndex: navigationShell.currentIndex,
      menu: menu,
      onSelect: (index) {
        final again = index == navigationShell.currentIndex;
        if (!again) Haptics.selection();
        navigationShell.goBranch(index, initialLocation: again);
        if (again) ref.read(tabReselectProvider.notifier).tap(index);
      },
      body: navigationShell,
    );
  }
}

/// Pages outside the tabs that still show the bar (Culture, Local guides,
/// the discovery pages). No tab is marked; a tab tap leaves the page.
class MainNavPage extends StatelessWidget {
  const MainNavPage({super.key, required this.child, this.menu});

  final Widget child;
  final Widget? menu;

  @override
  Widget build(BuildContext context) {
    return MainNavFrame(
      currentIndex: null,
      menu: menu,
      onSelect: (index) {
        Haptics.selection();
        context.go(AppTabs.paths.elementAt(index));
      },
      body: child,
    );
  }
}

/// The bar (phones) or rail (tablets and landscape) around a page:
/// Home, Explore, "+", Community, Profile.
///
/// Phones: bottom bar, the active tab marked by a gold bar above its icon,
/// and the raised "+" button in the middle. 600 px and wider: a side rail,
/// marked the same way on its start edge.
class MainNavFrame extends ConsumerWidget {
  const MainNavFrame({
    super.key,
    required this.body,
    required this.currentIndex,
    required this.onSelect,
    this.menu,
  });

  final Widget body;

  /// The selected tab, or null on a page outside the tabs.
  final int? currentIndex;
  final ValueChanged<int> onSelect;
  final Widget? menu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final open = ref.watch(discoveryMenuOpenProvider);
    final menuNotifier = ref.read(discoveryMenuOpenProvider.notifier);

    void select(int index) {
      menuNotifier.close();
      onSelect(index);
    }

    final tabs = [
      (LucideIcons.house, l10n.navHome),
      (LucideIcons.compass, l10n.navExplore),
      (LucideIcons.users, l10n.navCommunity),
      (LucideIcons.user, l10n.navProfile),
    ];

    Widget tab(int i, {required bool vertical}) => _NavItem(
      icon: tabs.elementAt(i).$1,
      label: tabs.elementAt(i).$2,
      selected: currentIndex == i,
      vertical: vertical,
      onTap: () => select(i),
    );

    final plus = _PlusButton(
      open: open,
      onPressed: () {
        Haptics.selection();
        menuNotifier.toggle();
      },
    );

    // The menu covers the page only; the bar stays usable.
    final page = Stack(
      children: [
        Positioned.fill(child: body),
        if (menu != null) Positioned.fill(child: menu!),
      ],
    );

    // The system back button closes the menu first.
    Widget closable(Widget child) => PopScope(
      canPop: !open,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) menuNotifier.close();
      },
      child: child,
    );

    final border = BorderSide(color: context.palette.border);

    if (context.windowSize != WindowSize.compact) {
      return closable(
        Scaffold(
          resizeToAvoidBottomInset: false,
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  border: BorderDirectional(end: border),
                ),
                child: SafeArea(
                  right: false,
                  child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.3,
                    child: SizedBox(
                      width: 96,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.lg,
                        ),
                        child: Column(
                          children: [
                            tab(AppTabs.home, vertical: true),
                            tab(AppTabs.explore, vertical: true),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: AppSpacing.sm,
                              ),
                              child: plus,
                            ),
                            tab(AppTabs.community, vertical: true),
                            tab(AppTabs.profile, vertical: true),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(child: page),
            ],
          ),
        ),
      );
    }

    // The page runs right down to the bar, so it scrolls behind the raised
    // "+", which floats over it as in the prototype. Screens end with their
    // own bottom padding, which keeps the last row clear of the button.
    return closable(
      Scaffold(
        // Each page's own Scaffold makes room for the keyboard. Making room
        // here too would take the keyboard's height away twice.
        resizeToAvoidBottomInset: false,
        body: page,
        floatingActionButton: plus,
        floatingActionButtonLocation: const _DiscoveryDock(),
        bottomNavigationBar: CustomPaint(
          painter: _BarPainter(context.colors.surface, border.color),
          child: SafeArea(
            top: false,
            // Labels grow with the system text size, but only up to 1.3x so
            // the tabs still fit side by side.
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(child: tab(AppTabs.home, vertical: false)),
                      Expanded(child: tab(AppTabs.explore, vertical: false)),
                      // Room for the raised "+" button.
                      const Expanded(child: SizedBox.shrink()),
                      Expanded(child: tab(AppTabs.community, vertical: false)),
                      Expanded(child: tab(AppTabs.profile, vertical: false)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DiscoveryDock extends FloatingActionButtonLocation {
  const _DiscoveryDock();
  static const inset = 8.0;

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry geometry) =>
      FloatingActionButtonLocation.centerDocked.getOffset(geometry) +
      const Offset(0, inset);
}

class _BarPainter extends CustomPainter {
  const _BarPainter(this.surface, this.edge);
  final Color surface;
  final Color edge;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    // A 34 px radius leaves six pixels of space around the button.
    const y = _DiscoveryDock.inset;
    final rim = Path()
      ..moveTo(0, 0)
      ..lineTo(x - 52, 0)
      ..cubicTo(x - 40, 0, x - 36, 0, x - 34, y + 4)
      ..cubicTo(x - 32, y + 22, x - 19, y + 34, x, y + 34)
      ..cubicTo(x + 19, y + 34, x + 32, y + 22, x + 34, y + 4)
      ..cubicTo(x + 36, 0, x + 40, 0, x + 52, 0)
      ..lineTo(size.width, 0);
    final bar = Path.from(rim)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(bar, Paint()..color = surface);
    canvas.drawPath(
      rim,
      Paint()
        ..color = edge
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.surface != surface || old.edge != edge;
}

/// The navy "+" in the middle of the bar; turns into "x" while the menu is
/// open.
class _PlusButton extends StatelessWidget {
  const _PlusButton({required this.open, required this.onPressed});

  final bool open;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Semantics(
      button: true,
      expanded: open,
      label: open ? l10n.discoveryClose : l10n.discoveryOpen,
      excludeSemantics: true,
      child: Tooltip(
        message: open ? l10n.discoveryClose : l10n.discoveryOpen,
        child: PressableScale(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onPressed,
            child: Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: context.colors.primary,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: context.colors.primary.withValues(alpha: 0.22),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              // "+" turned an eighth of a turn clockwise is "x": one icon
              // that rotates smoothly, as in the prototype.
              child: AnimatedRotation(
                turns: open ? 0.125 : 0,
                duration: _plusTurn,
                curve: AppMotion.standard,
                child: Icon(
                  LucideIcons.plus,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? context.colors.onPrimary
                      : context.palette.accentGold,
                  size: 26,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// How long the "+" takes to turn into "x" (slower than a tap feedback).
const Duration _plusTurn = Duration(milliseconds: 420);

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.vertical,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;

  /// True in the side rail: the gold marker sits on the start edge.
  final bool vertical;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? context.colors.primary
        : context.palette.textTertiary;
    final gold = context.palette.accentGold;
    final marker = AnimatedContainer(
      duration: AppMotion.medium,
      curve: AppMotion.standard,
      width: vertical ? 3 : (selected ? 22 : 0),
      height: vertical ? (selected ? 28 : 0) : 3,
      decoration: BoxDecoration(
        color: gold,
        borderRadius: BorderRadius.circular(2),
      ),
    );
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!vertical) ...[
          SizedBox(height: 3, child: Center(child: marker)),
          const SizedBox(height: 8),
        ],
        AnimatedScale(
          scale: selected ? 1.08 : 1,
          duration: AppMotion.short,
          child: Icon(icon, size: 22, color: color),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: context.text.bodySmall?.copyWith(
            fontSize: 11,
            color: color,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
      ],
    );

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: vertical
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Row(
                    children: [
                      SizedBox(width: 3, child: Center(child: marker)),
                      Expanded(child: content),
                    ],
                  ),
                )
              : Center(child: content),
        ),
      ),
    );
  }
}
