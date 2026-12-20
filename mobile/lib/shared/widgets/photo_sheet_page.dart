import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_spacing.dart';
import '../extensions/context_x.dart';
import 'circle_icon_button.dart';

/// A full-bleed photo with the page on a white sheet whose rounded top
/// rises over it, as in the prototype's place pages. The back button stays
/// in view while the sheet scrolls up over the photo.
class PhotoSheetPage extends StatelessWidget {
  const PhotoSheetPage({
    super.key,
    required this.photo,
    required this.child,
    this.photoHeight = 320,
  });

  final Widget photo;
  final Widget child;
  final double photoHeight;

  /// How far the sheet rises over the photo.
  static const double overlap = 32;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Stack(
      children: [
        CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: SizedBox(
                height: photoHeight + overlap,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: photoHeight + overlap,
                      child: photo,
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: overlap,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: context.colors.surface,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(overlap),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: context.colors.primary.withValues(
                                alpha: 0.10,
                              ),
                              blurRadius: 16,
                              offset: const Offset(0, -4),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: ColoredBox(color: context.colors.surface, child: child),
            ),
          ],
        ),
        PositionedDirectional(
          top: top + AppSpacing.xs,
          start: AppSpacing.md,
          child: CircleIconButton(
            icon: context.isRtl
                ? LucideIcons.chevronRight
                : LucideIcons.chevronLeft,
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => context.pop(),
          ),
        ),
      ],
    );
  }
}
