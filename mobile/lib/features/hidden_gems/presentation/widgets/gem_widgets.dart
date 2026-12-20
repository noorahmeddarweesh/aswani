import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/dashed_border.dart';
import '../../../../shared/widgets/eyebrow.dart';
import '../../domain/entities/hidden_gem.dart';

IconData gemCategoryIcon(GemCategory c) => switch (c) {
  GemCategory.hiddenNature => LucideIcons.map,
  GemCategory.nubianCorners => LucideIcons.palette,
  GemCategory.localFood => LucideIcons.heart,
  GemCategory.quietNile => LucideIcons.compass,
};

String gemCategoryLabel(AppLocalizations l10n, GemCategory c) => switch (c) {
  GemCategory.hiddenNature => l10n.gemCategoryNature,
  GemCategory.nubianCorners => l10n.gemCategoryNubian,
  GemCategory.localFood => l10n.gemCategoryFood,
  GemCategory.quietNile => l10n.gemCategoryNile,
};

String gemDifficultyLabel(AppLocalizations l10n, GemDifficulty d) =>
    switch (d) {
      GemDifficulty.easy => l10n.gemDifficultyEasy,
      GemDifficulty.moderate => l10n.gemDifficultyModerate,
      GemDifficulty.hard => l10n.gemDifficultyHard,
    };

(IconData, String) gemHighlight(AppLocalizations l10n, GemHighlight h) =>
    switch (h) {
      GemHighlight.nileView => (LucideIcons.map, l10n.gemHlNileView),
      GemHighlight.localTip => (LucideIcons.users, l10n.gemHlLocalTip),
      GemHighlight.checkAccess => (
        LucideIcons.footprints,
        l10n.gemHlCheckAccess,
      ),
      GemHighlight.photoSpot => (LucideIcons.camera, l10n.gemHlPhotoSpot),
      GemHighlight.localTaste => (LucideIcons.coffee, l10n.gemHlLocalTaste),
      GemHighlight.quietPlace => (LucideIcons.leaf, l10n.gemHlQuietPlace),
    };

/// The navy compass medal with the clues revealed ("1/3").
class CompassMedallion extends StatelessWidget {
  const CompassMedallion({
    super.key,
    required this.revealed,
    required this.total,
    this.done = false,
  });

  final int revealed;
  final int total;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final gold = context.palette.accentGold;
    return Semantics(
      label: context.l10n.gemCluesCount(revealed, total),
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: 140,
        child: Stack(
          children: [
            Container(
              width: 128,
              height: 128,
              decoration: BoxDecoration(
                color: context.colors.primary,
                shape: BoxShape.circle,
                border: Border.all(color: gold, width: 1.5),
              ),
              child: Icon(
                done ? LucideIcons.circleCheck : LucideIcons.compass,
                color: gold,
                size: 56,
              ),
            ),
            PositionedDirectional(
              end: 4,
              bottom: 4,
              child: Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: gold,
                  shape: BoxShape.circle,
                  border: Border.all(color: context.colors.surface, width: 4),
                ),
                child: Text(
                  '$revealed/$total',
                  style: context.text.labelMedium?.copyWith(
                    color: context.colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A gem under "Nearby discoveries": photo, clues badge, tag and teaser.
class GemCard extends StatelessWidget {
  const GemCard({
    super.key,
    required this.summary,
    required this.onTap,
    this.width,
  });

  final GemSummary summary;
  final VoidCallback onTap;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final lang = Localizations.localeOf(context).languageCode;
    final g = summary.gem;
    final found = g.status == GemStatus.discovered;
    const shape = BorderRadiusDirectional.only(
      topStart: Radius.circular(AppRadii.xl),
      topEnd: Radius.circular(AppRadii.xl),
      bottomStart: Radius.circular(AppRadii.xl),
      bottomEnd: Radius.circular(64),
    );
    return SizedBox(
      width: width,
      child: Semantics(
        button: true,
        label: [
          g.teaserTitle(lang),
          gemCategoryLabel(l10n, g.category),
          if (found) l10n.gemStatusDiscovered,
        ].join(', '),
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadii.xlAll,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 1.2,
                child: ClipRRect(
                  borderRadius: shape.resolve(Directionality.of(context)),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AppImage(g.image),
                      PositionedDirectional(
                        top: AppSpacing.sm,
                        end: AppSpacing.sm,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: context.colors.surface,
                            borderRadius: AppRadii.pillAll,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                found
                                    ? LucideIcons.circleCheck
                                    : LucideIcons.compass,
                                size: 20,
                                color: found
                                    ? palette.success
                                    : context.colors.primary,
                              ),
                              Text(
                                '${g.clueCount}',
                                style: context.text.labelSmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Eyebrow(
                '${gemCategoryLabel(l10n, g.category)} • ${g.tag(lang)}'
                    .toUpperCase(),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                g.teaserTitle(lang),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.text.titleMedium,
              ),
              const SizedBox(height: AppSpacing.xxs),
              Row(
                children: [
                  Icon(
                    found ? LucideIcons.circleCheck : LucideIcons.mapPin,
                    size: 16,
                    color: found ? palette.success : palette.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.xxs),
                  Flexible(
                    child: Text(
                      found ? l10n.gemStatusDiscovered : l10n.gemsAccessNote,
                      style: context.text.bodySmall,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A clue: numbered when revealed, locked otherwise.
class ClueTile extends StatelessWidget {
  const ClueTile({super.key, required this.number, this.clue, this.total});

  final int number;
  final GemClue? clue;

  /// Set on locked tiles so the last one says "final".
  final int? total;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final lang = Localizations.localeOf(context).languageCode;
    final c = clue;
    if (c == null) {
      return DashedBorder(
        color: palette.border,
        radius: AppRadii.xl,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: palette.surfaceMuted.withValues(alpha: 0.6),
            borderRadius: AppRadii.xlAll,
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: context.colors.surface,
                child: Icon(
                  LucideIcons.lock,
                  size: 18,
                  color: palette.textTertiary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  number == total
                      ? l10n.gemRevealFinal
                      : l10n.gemRevealClueN(number),
                  style: context.text.bodyMedium?.copyWith(
                    color: palette.textTertiary,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.selectedTint,
        borderRadius: AppRadii.xlAll,
        border: Border.all(color: palette.selectedBorder),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: palette.link,
            child: Text(
              '${c.number}',
              style: context.text.labelLarge?.copyWith(
                color: context.colors.onPrimary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              c.text(lang),
              style: context.text.bodyLarge?.copyWith(color: palette.ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// The area around a revealed gem: a drawn river and a pin, never a map
/// with an exact point.
class AreaPreview extends StatelessWidget {
  const AreaPreview({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Container(
        height: 180,
        decoration: BoxDecoration(
          color: palette.surfaceMuted,
          borderRadius: AppRadii.xlAll,
          border: Border.all(color: palette.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: CustomPaint(
          painter: _RiverPainter(palette.highlight.withValues(alpha: 0.35)),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  LucideIcons.mapPin,
                  size: 36,
                  color: context.colors.primary,
                ),
                const SizedBox(height: AppSpacing.xs),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: context.colors.surface,
                    borderRadius: AppRadii.mdAll,
                  ),
                  child: Text(
                    label,
                    style: context.text.labelLarge?.copyWith(
                      color: palette.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RiverPainter extends CustomPainter {
  const _RiverPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.42, 0)
      ..lineTo(w * 0.72, 0)
      ..lineTo(w * 0.50, h)
      ..lineTo(w * 0.20, h)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_RiverPainter old) => old.color != color;
}
