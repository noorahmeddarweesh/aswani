import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/responsive/window_size.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/app_segmented.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../../shared/widgets/circle_icon_button.dart';
import '../../../../shared/widgets/eyebrow.dart';
import '../../../../shared/widgets/icon_choice_strip.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../hidden_gems/hidden_gems_routes.dart';
import '../../domain/entities/passport.dart';
import '../../passport_routes.dart';
import '../viewmodels/passport_view_models.dart';
import '../widgets/passport_widgets.dart';

/// The Digital SYENU Passport: stamps by collection, and achievements.
class PassportCollectionScreen extends ConsumerStatefulWidget {
  const PassportCollectionScreen({
    super.key,
    this.category = StampCategory.temples,
    this.showAchievements = false,
  });

  final StampCategory category;
  final bool showAchievements;

  @override
  ConsumerState<PassportCollectionScreen> createState() =>
      _PassportCollectionScreenState();
}

class _PassportCollectionScreenState
    extends ConsumerState<PassportCollectionScreen> {
  late StampCategory _category = widget.category;
  late bool _achievements = widget.showAchievements;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppTopBar(
        title: l10n.passportCollectionTitle,
        trailing: CircleIconButton(
          icon: LucideIcons.trophy,
          tooltip: l10n.passportAchievements,
          onPressed: () => context.push(PassportRoutes.achievements),
        ),
      ),
      body: SafeArea(
        top: false,
        child: MaxWidthBox(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.xs,
              AppSpacing.screen,
              AppSpacing.xxl,
            ),
            children: [
              AppSegmented<bool>(
                segments: [
                  Segment(false, l10n.passportCollections),
                  Segment(true, l10n.passportAchievements),
                ],
                selected: _achievements,
                onChanged: (v) => setState(() => _achievements = v),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (_achievements)
                ..._achievementList(context)
              else
                ..._collection(context),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _collection(BuildContext context) {
    final l10n = context.l10n;
    final async = ref.watch(stampsProvider(_category));
    return [
      IconChoiceStrip<StampCategory>(
        choices: [
          for (final c in StampCategory.values)
            IconChoice(c, stampCategoryIcon(c), stampCategoryLabel(l10n, c)),
        ],
        selected: _category,
        onSelected: (c) => setState(() => _category = c),
      ),
      const SizedBox(height: AppSpacing.xl),
      Eyebrow(l10n.passportSeries, color: context.palette.accentGold),
      const SizedBox(height: AppSpacing.xs),
      Text(
        stampCategoryLabel(l10n, _category),
        style: context.text.headlineLarge,
      ),
      const SizedBox(height: AppSpacing.xs),
      Text(l10n.passportSeriesBody, style: context.text.bodyMedium),
      const SizedBox(height: AppSpacing.xl),
      switch (async) {
        AsyncData(:final value) when value.isEmpty => EmptyState(
          message: l10n.passportCollectionEmpty,
          icon: LucideIcons.award,
        ),
        AsyncData(:final value) => _Grid(
          stamps: value,
          columns: context.windowSize == WindowSize.compact ? 2 : 3,
          // A secret hidden place opens its gem's hunt; the rest their stamp.
          onOpen: (stamp) => context.push(
            stamp.isSecret && stamp.gemId != null
                ? HiddenGemsRoutes.gem(stamp.gemId!)
                : PassportRoutes.stamp(stamp.id),
          ),
        ),
        AsyncError(:final error) => ErrorState(
          message: l10n.errorFor(
            error is Failure ? error.code : ErrorCodes.unknown,
          ),
          onRetry: () => ref.invalidate(stampsProvider(_category)),
        ),
        _ => const Row(
          children: [
            Expanded(child: SkeletonBox(height: 240)),
            SizedBox(width: AppSpacing.lg),
            Expanded(child: SkeletonBox(height: 240)),
          ],
        ),
      },
    ];
  }

  List<Widget> _achievementList(BuildContext context) {
    final l10n = context.l10n;
    final async = ref.watch(achievementsProvider);
    return switch (async) {
      AsyncData(:final value) => [
        AchievementsView(
          achievements: value,
          rankTitle: ref
              .watch(passportSummaryProvider)
              .value
              ?.rankTitle(Localizations.localeOf(context).languageCode),
        ),
      ],
      AsyncError(:final error) => [
        ErrorState(
          message: l10n.errorFor(
            error is Failure ? error.code : ErrorCodes.unknown,
          ),
          onRetry: () => ref.invalidate(achievementsProvider),
        ),
      ],
      _ => [
        for (var i = 0; i < 3; i++) ...[
          const SkeletonBox(height: 96),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    };
  }
}

/// Stamps in rows; each card is as tall as its content (long names wrap).
class _Grid extends StatelessWidget {
  const _Grid({
    required this.stamps,
    required this.columns,
    required this.onOpen,
  });

  final List<Stamp> stamps;
  final int columns;
  final ValueChanged<Stamp> onOpen;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var start = 0; start < stamps.length; start += columns) {
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xl),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = start; i < start + columns; i++) ...[
                if (i > start) const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: i < stamps.length
                      ? StampPostcard(
                          key: ValueKey(stamps[i].id),
                          stamp: stamps[i],
                          tilt: i.isEven ? -3 : 3,
                          onTap: () => onOpen(stamps[i]),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}
