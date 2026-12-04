import 'dart:math' as math;

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/utils/dates.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/dashed_border.dart';
import '../../domain/entities/passport.dart';

IconData stampCategoryIcon(StampCategory c) => switch (c) {
  StampCategory.temples => LucideIcons.landmark,
  StampCategory.museums => LucideIcons.palette,
  StampCategory.islands => LucideIcons.map,
  StampCategory.localExperiences => LucideIcons.users,
};

String stampCategoryLabel(AppLocalizations l10n, StampCategory c) =>
    switch (c) {
      StampCategory.temples => l10n.stampCategoryTemples,
      StampCategory.museums => l10n.stampCategoryMuseums,
      StampCategory.islands => l10n.stampCategoryIslands,
      StampCategory.localExperiences => l10n.stampCategoryLocal,
    };

String stampKindLabel(AppLocalizations l10n, StampCategory c) => switch (c) {
  StampCategory.temples => l10n.stampKindTemples,
  StampCategory.museums => l10n.stampKindMuseums,
  StampCategory.islands => l10n.stampKindIslands,
  StampCategory.localExperiences => l10n.stampKindLocal,
};

IconData achievementIcon(AchievementKind k) => switch (k) {
  AchievementKind.stamp => LucideIcons.award,
  AchievementKind.temple => LucideIcons.landmark,
  AchievementKind.museum => LucideIcons.palette,
  AchievementKind.island => LucideIcons.map,
  AchievementKind.local => LucideIcons.heart,
  AchievementKind.collector => LucideIcons.trophy,
};

/// The square stamp: dashed edge, category icon and the place's word.
class StampMark extends StatelessWidget {
  const StampMark({super.key, required this.stamp, this.size = 112});

  final Stamp stamp;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final collected = stamp.isCollected;
    final ink = collected ? context.colors.primary : palette.textTertiary;
    return ExcludeSemantics(
      child: Transform.rotate(
        angle: -4 * math.pi / 180,
        child: DashedBorder(
          color: collected ? palette.accentGold : palette.border,
          radius: AppRadii.sm,
          strokeWidth: 2,
          child: Container(
            width: size,
            height: size * 1.25,
            padding: const EdgeInsets.all(AppSpacing.xs),
            decoration: BoxDecoration(
              color: collected
                  ? palette.accentGold.withValues(alpha: 0.10)
                  : palette.surfaceMuted,
              borderRadius: AppRadii.smAll,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(stampCategoryIcon(stamp.category), color: ink, size: 32),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  stamp.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: context.text.labelLarge?.copyWith(
                    color: ink,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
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

/// A stamp in the collection grid: a tilted postcard with the photo.
class StampPostcard extends StatelessWidget {
  const StampPostcard({
    super.key,
    required this.stamp,
    required this.tilt,
    required this.onTap,
  });

  final Stamp stamp;

  /// Degrees; alternate the sign so the grid looks hand-placed.
  final double tilt;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final lang = Localizations.localeOf(context).languageCode;
    final collected = stamp.isCollected;
    final frame = collected ? palette.accentGold : palette.link;
    final status = collected
        ? l10n.stampCollectedOn(formatDay(context, stamp.collectedAt!))
        : l10n.stampUndiscovered(stamp.xp);

    return Semantics(
      button: true,
      label: '${stamp.name(lang)}, $status',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.lgAll,
        child: Column(
          children: [
            Transform.rotate(
              angle: tilt * math.pi / 180,
              child: DashedBorder(
                color: frame,
                radius: AppRadii.xs,
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  color: frame.withValues(alpha: 0.08),
                  child: AspectRatio(
                    aspectRatio: 0.78,
                    child: Stack(
                      clipBehavior: Clip.none,
                      fit: StackFit.expand,
                      children: [
                        AppImage(stamp.image),
                        PositionedDirectional(
                          start: 0,
                          end: 0,
                          bottom: AppSpacing.md,
                          child: Container(
                            color: context.colors.primary,
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.xxs,
                            ),
                            child: Text(
                              l10n.stampBand,
                              textAlign: TextAlign.center,
                              style: context.text.labelSmall?.copyWith(
                                color: context.colors.onPrimary,
                                letterSpacing: context.isRtl ? 0 : 1.5,
                              ),
                            ),
                          ),
                        ),
                        PositionedDirectional(
                          end: -AppSpacing.xs,
                          bottom: -AppSpacing.xs,
                          child: Container(
                            padding: const EdgeInsets.all(AppSpacing.xs),
                            decoration: BoxDecoration(
                              color: context.colors.primary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: context.colors.surface,
                                width: 3,
                              ),
                            ),
                            child: Icon(
                              collected
                                  ? LucideIcons.check
                                  : stampCategoryIcon(stamp.category),
                              size: 18,
                              color: palette.accentGold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              stamp.name(lang),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.text.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              status,
              textAlign: TextAlign.center,
              style: context.text.bodySmall?.copyWith(
                color: collected ? palette.success : palette.link,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A row under "Recent stamps".
class RecentStampTile extends StatelessWidget {
  const RecentStampTile({super.key, required this.stamp, required this.onTap});

  final Stamp stamp;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      leading: AppImage(stamp.image, borderRadius: AppRadii.mdAll).sized(56),
      title: Text(stamp.name(lang)),
      subtitle: Text(
        context.l10n.stampCollectedOn(formatDay(context, stamp.collectedAt!)),
      ),
      trailing: Icon(LucideIcons.award, color: context.palette.accentGold),
    );
  }
}

extension on Widget {
  Widget sized(double s) => SizedBox.square(dimension: s, child: this);
}

/// One achievement: icon, title, what to do, and progress or the date.
class AchievementTile extends StatelessWidget {
  const AchievementTile({super.key, required this.achievement});

  final Achievement achievement;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final lang = Localizations.localeOf(context).languageCode;
    final a = achievement;
    final done = a.isUnlocked;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: done ? palette.accentGold.withValues(alpha: 0.10) : null,
        borderRadius: AppRadii.xlAll,
        border: Border.all(
          color: done
              ? palette.accentGold.withValues(alpha: 0.5)
              : palette.border,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: done ? context.colors.primary : palette.surfaceMuted,
              shape: BoxShape.circle,
            ),
            child: Icon(
              achievementIcon(a.kind),
              color: done ? palette.accentGold : palette.textTertiary,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.title(lang), style: context.text.titleSmall),
                const SizedBox(height: 2),
                Text(a.description(lang), style: context.text.bodySmall),
                const SizedBox(height: AppSpacing.xs),
                if (done)
                  Text(
                    l10n.achievementDone(formatDay(context, a.unlockedAt!)),
                    style: context.text.labelMedium?.copyWith(
                      color: palette.success,
                    ),
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: AppRadii.pillAll,
                          child: LinearProgressIndicator(
                            value: a.target == 0 ? 0 : a.progress / a.target,
                            minHeight: 4,
                            backgroundColor: palette.surfaceMuted,
                            color: palette.link,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        l10n.achievementLocked(a.progress, a.target),
                        style: context.text.labelMedium,
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
