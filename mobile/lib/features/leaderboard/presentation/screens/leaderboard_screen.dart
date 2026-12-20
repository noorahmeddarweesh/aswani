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
import '../../../../shared/widgets/eyebrow.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../domain/entities/leaderboard.dart';
import '../../leaderboard_routes.dart';
import '../viewmodels/leaderboard_view_models.dart';
import '../widgets/leaderboard_widgets.dart';

/// "We explore, and rise together.": explorers, contributors and teams,
/// by week, month or all time.
class LeaderboardScreen extends ConsumerStatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  ConsumerState<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends ConsumerState<LeaderboardScreen> {
  LeaderPeriod _period = LeaderPeriod.weekly;
  LeaderBoard _board = LeaderBoard.explorers;

  void _open(LeaderEntry e) =>
      context.push(LeaderboardRoutes.entry(_board, e.id, _period));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final async = ref.watch(leaderboardProvider((_board, _period)));
    return Scaffold(
      appBar: AppTopBar(title: l10n.leaderTitle),
      body: SafeArea(
        top: false,
        child: MaxWidthBox(
          child: RefreshIndicator(
            onRefresh: () =>
                ref.refresh(leaderboardProvider((_board, _period)).future),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.xs,
                AppSpacing.screen,
                AppSpacing.xxl,
              ),
              children: [
                Eyebrow(l10n.leaderEyebrow, color: context.palette.link),
                const SizedBox(height: AppSpacing.xs),
                Text(l10n.leaderHeadline, style: context.text.displaySmall),
                const SizedBox(height: AppSpacing.lg),
                AppSegmented<LeaderPeriod>(
                  segments: [
                    Segment(LeaderPeriod.weekly, l10n.leaderWeekly),
                    Segment(LeaderPeriod.monthly, l10n.leaderMonthly),
                    Segment(LeaderPeriod.allTime, l10n.leaderAllTime),
                  ],
                  selected: _period,
                  onChanged: (p) => setState(() => _period = p),
                ),
                const SizedBox(height: AppSpacing.md),
                BoardChips(
                  selected: _board,
                  onChanged: (b) => setState(() => _board = b),
                ),
                const SizedBox(height: AppSpacing.lg),
                ...switch (async) {
                  AsyncData(:final value) when value.entries.isEmpty => [
                    EmptyState(
                      message: l10n.leaderEmpty,
                      icon: LucideIcons.trophy,
                    ),
                  ],
                  AsyncData(:final value) => [
                    LeaderTopCard(
                      board: value.board,
                      entry: value.entries.first,
                      onTap: () => _open(value.entries.first),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    for (final e in [...value.entries, ?value.me]) ...[
                      LeaderRow(
                        key: ValueKey('${value.board.wire}_${e.id}'),
                        board: value.board,
                        entry: e,
                        onTap: () => _open(e),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      l10n.leaderFooter,
                      textAlign: TextAlign.center,
                      style: context.text.bodySmall,
                    ),
                  ],
                  AsyncError(:final error) => [
                    ErrorState(
                      message: l10n.errorFor(
                        error is Failure ? error.code : ErrorCodes.unknown,
                      ),
                      onRetry: () => ref.invalidate(
                        leaderboardProvider((_board, _period)),
                      ),
                    ),
                  ],
                  _ => [
                    const SkeletonBox(height: 180),
                    for (var i = 0; i < 4; i++) ...[
                      const SizedBox(height: AppSpacing.sm),
                      const SkeletonBox(height: 72),
                    ],
                  ],
                },
              ],
            ),
          ),
        ),
      ),
    );
  }
}
