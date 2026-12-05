import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/responsive/window_size.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/utils/dates.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../domain/entities/leaderboard.dart';
import '../viewmodels/leaderboard_view_models.dart';
import '../widgets/leaderboard_widgets.dart';

/// One explorer, contributor or team: where they stand and what is next.
class LeaderScreen extends ConsumerWidget {
  const LeaderScreen({
    super.key,
    required this.board,
    required this.id,
    required this.period,
  });

  final LeaderBoard board;
  final String id;
  final LeaderPeriod period;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final palette = context.palette;
    final lang = Localizations.localeOf(context).languageCode;
    final key = (board, id, period);
    final async = ref.watch(leaderDetailProvider(key));
    final onBrand = context.colors.onPrimary;
    return Scaffold(
      appBar: AppTopBar(title: l10n.leaderTitle),
      body: SafeArea(
        top: false,
        child: MaxWidthBox(
          child: switch (async) {
            AsyncData(:final value) => ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.md,
                AppSpacing.screen,
                AppSpacing.xxl,
              ),
              children: [
                Center(
                  child: Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: palette.selectedTint,
                      borderRadius: AppRadii.xlAll,
                    ),
                    child: Icon(
                      LucideIcons.trophy,
                      color: palette.link,
                      size: 40,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  value.entry.name,
                  textAlign: TextAlign.center,
                  style: context.text.headlineLarge,
                ),
                Text(
                  '${leaderUnit(l10n, board)} · #${value.entry.rank}',
                  textAlign: TextAlign.center,
                  style: context.text.bodySmall,
                ),
                const SizedBox(height: AppSpacing.lg),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: context.colors.primary,
                    borderRadius: AppRadii.xlAll,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${value.entry.value}',
                        style: context.text.displaySmall?.copyWith(
                          color: onBrand,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        leaderUnit(l10n, board),
                        style: context.text.titleSmall?.copyWith(
                          color: onBrand,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Semantics(
                        label: l10n.leaderNextLevel,
                        value: '${(value.progress * 100).round()}%',
                        child: ClipRRect(
                          borderRadius: AppRadii.pillAll,
                          child: LinearProgressIndicator(
                            value: value.progress,
                            minHeight: 6,
                            backgroundColor: onBrand.withValues(alpha: 0.85),
                            color: palette.accentGold,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          l10n.leaderNextLevel,
                          style: context.text.bodySmall?.copyWith(
                            color: onBrand.withValues(alpha: 0.8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: palette.accentGold.withValues(alpha: 0.10),
                    borderRadius: AppRadii.lgAll,
                    border: BorderDirectional(
                      end: BorderSide(color: palette.accentGold, width: 3),
                    ),
                  ),
                  child: Text(
                    board == LeaderBoard.contributors
                        ? l10n.leaderRepNote
                        : l10n.leaderXpNote,
                    style: context.text.bodySmall,
                  ),
                ),
                if (value.achievements.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xl),
                  SectionHeader(title: l10n.leaderLatest),
                  const SizedBox(height: AppSpacing.sm),
                  for (final a in value.achievements)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          borderRadius: AppRadii.lgAll,
                          border: Border.all(color: palette.border),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              LucideIcons.award,
                              color: context.colors.primary,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                a.title(lang),
                                style: context.text.bodyMedium,
                              ),
                            ),
                            Text(
                              formatDay(context, a.date),
                              style: context.text.labelSmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ],
            ),
            AsyncError(:final error) => ErrorState(
              message: l10n.errorFor(
                error is Failure ? error.code : ErrorCodes.unknown,
              ),
              onRetry: () => ref.invalidate(leaderDetailProvider(key)),
            ),
            _ => const Padding(
              padding: AppSpacing.screenPadding,
              child: Column(
                children: [
                  SkeletonBox(height: 88, width: 88),
                  SizedBox(height: AppSpacing.lg),
                  SkeletonBox(height: 160),
                ],
              ),
            ),
          },
        ),
      ),
    );
  }
}
