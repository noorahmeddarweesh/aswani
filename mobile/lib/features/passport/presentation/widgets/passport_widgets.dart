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
  StampCategory.hiddenPlaces => LucideIcons.sparkles,
};

String stampCategoryLabel(AppLocalizations l10n, StampCategory c) =>
    switch (c) {
      StampCategory.temples => l10n.stampCategoryTemples,
      StampCategory.museums => l10n.stampCategoryMuseums,
      StampCategory.islands => l10n.stampCategoryIslands,
      StampCategory.localExperiences => l10n.stampCategoryLocal,
      StampCategory.hiddenPlaces => l10n.stampCategoryHidden,
    };

String stampKindLabel(AppLocalizations l10n, StampCategory c) => switch (c) {
  StampCategory.temples => l10n.stampKindTemples,
  StampCategory.museums => l10n.stampKindMuseums,
  StampCategory.islands => l10n.stampKindIslands,
  StampCategory.localExperiences => l10n.stampKindLocal,
  StampCategory.hiddenPlaces => l10n.stampKindHidden,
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
    final secret = stamp.isSecret;
    final frame = collected ? palette.accentGold : palette.link;
    final status = collected
        ? l10n.stampCollectedOn(formatDay(context, stamp.collectedAt!))
        : secret
        ? l10n.stampSecretHint
        : l10n.stampUndiscovered(stamp.xp);
    final name = secret ? l10n.stampSecretTitle : stamp.name(lang);

    return Semantics(
      button: true,
      label: '$name, $status',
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
                        if (secret)
                          ColoredBox(color: palette.selectedTint)
                        else
                          AppImage(stamp.image, placeName: stamp.name('en')),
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
                                  : secret
                                  ? LucideIcons.compass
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
              name,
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
      leading: AppImage(
        stamp.image,
        placeName: stamp.name('en'),
        borderRadius: AppRadii.mdAll,
      ).sized(56),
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

/// Achievements as in the design: a summary card, then a grid of badges,
/// locked ones greyed with a lock.
class AchievementsView extends StatelessWidget {
  const AchievementsView({
    super.key,
    required this.achievements,
    this.rankTitle,
  });

  final List<Achievement> achievements;
  final String? rankTitle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final done = achievements.where((a) => a.isUnlocked).length;
    final total = achievements.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: palette.selectedTint,
            borderRadius: AppRadii.xlAll,
          ),
          child: Column(
            children: [
              Align(
                alignment: AlignmentDirectional.topEnd,
                child: Icon(
                  LucideIcons.trophy,
                  color: palette.accentGold,
                  size: 32,
                ),
              ),
              if (rankTitle case final title?)
                Text(title, style: context.text.labelSmall),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                l10n.achievementsDoneCount(done),
                textAlign: TextAlign.center,
                style: context.text.headlineMedium?.copyWith(
                  color: palette.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.achievementsKeepGoing,
                textAlign: TextAlign.center,
                style: context.text.bodySmall,
              ),
              const SizedBox(height: AppSpacing.md),
              ClipRRect(
                borderRadius: AppRadii.pillAll,
                child: LinearProgressIndicator(
                  value: total == 0 ? 0 : done / total,
                  minHeight: 6,
                  backgroundColor: context.colors.surface,
                  color: palette.accentGold,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _BadgeGrid(achievements: achievements),
      ],
    );
  }
}

class _BadgeGrid extends StatelessWidget {
  const _BadgeGrid({required this.achievements});

  final List<Achievement> achievements;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < achievements.length; i += 2) {
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _Badge(achievement: achievements[i])),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: i + 1 < achievements.length
                      ? _Badge(achievement: achievements[i + 1])
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.achievement});

  final Achievement achievement;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final lang = Localizations.localeOf(context).languageCode;
    final a = achievement;
    final done = a.isUnlocked;
    const arch = BorderRadius.only(
      topLeft: Radius.circular(32),
      topRight: Radius.circular(32),
      bottomLeft: Radius.circular(AppRadii.md),
      bottomRight: Radius.circular(AppRadii.md),
    );
    return Semantics(
      label: [
        a.title(lang),
        a.description(lang),
        if (done)
          l10n.achievementDone(formatDay(context, a.unlockedAt!))
        else
          l10n.achievementLocked(a.progress, a.target),
      ].join(', '),
      excludeSemantics: true,
      child: Tooltip(
        message: a.description(lang),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: done
                ? palette.accentGold.withValues(alpha: 0.10)
                : palette.surfaceMuted,
            borderRadius: AppRadii.xlAll,
            border: done
                ? Border.all(color: palette.accentGold.withValues(alpha: 0.5))
                : null,
          ),
          child: Column(
            children: [
              Align(
                alignment: AlignmentDirectional.topStart,
                child: Icon(
                  done ? LucideIcons.circleCheck : LucideIcons.lock,
                  size: 16,
                  color: done ? palette.success : palette.textTertiary,
                ),
              ),
              Container(
                width: 64,
                height: 72,
                decoration: BoxDecoration(
                  color: done ? context.colors.primary : context.colors.surface,
                  borderRadius: arch,
                ),
                child: Icon(
                  achievementIcon(a.kind),
                  size: 28,
                  color: done ? palette.accentGold : palette.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                a.title(lang),
                textAlign: TextAlign.center,
                style: context.text.titleSmall?.copyWith(
                  color: done ? palette.ink : palette.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                done
                    ? formatDay(context, a.unlockedAt!)
                    : '${a.progress} / ${a.target}',
                style: context.text.labelSmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
