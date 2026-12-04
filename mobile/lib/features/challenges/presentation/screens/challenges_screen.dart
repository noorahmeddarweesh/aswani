import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/assets/app_images.dart';
import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/responsive/window_size.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../../shared/widgets/eyebrow.dart';
import '../../../../shared/widgets/motion.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../challenges_routes.dart';
import '../../domain/entities/challenge.dart';
import '../viewmodels/challenges_view_models.dart';
import '../widgets/challenge_widgets.dart';

/// "One clear step. A rewarding discovery.": today's and this week's
/// challenges.
class ChallengesScreen extends ConsumerStatefulWidget {
  const ChallengesScreen({super.key});

  @override
  ConsumerState<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends ConsumerState<ChallengesScreen> {
  ChallengePeriod _period = ChallengePeriod.daily;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final async = ref.watch(challengesProvider);

    return Scaffold(
      appBar: AppTopBar(title: l10n.questsTitle),
      body: SafeArea(
        top: false,
        child: MaxWidthBox(
          child: RefreshIndicator(
            onRefresh: () => ref.refresh(challengesProvider.future),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.xs,
                AppSpacing.screen,
                AppSpacing.xxl,
              ),
              children: [
                _Hero(
                  totals: async.value == null
                      ? null
                      : challengeTotals(async.value!),
                ),
                const SizedBox(height: AppSpacing.lg),
                SegmentedButton<ChallengePeriod>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: ChallengePeriod.daily,
                      label: Text(l10n.questsDaily),
                    ),
                    ButtonSegment(
                      value: ChallengePeriod.weekly,
                      label: Text(l10n.questsWeekly),
                    ),
                  ],
                  selected: {_period},
                  onSelectionChanged: (s) {
                    Haptics.selection();
                    setState(() => _period = s.first);
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                Text(l10n.questsHint, style: context.text.bodyMedium),
                const SizedBox(height: AppSpacing.md),
                ...switch (async) {
                  AsyncData(:final value) => _cards(context, value),
                  AsyncError(:final error) => [
                    ErrorState(
                      message: l10n.errorFor(
                        error is Failure ? error.code : ErrorCodes.unknown,
                      ),
                      onRetry: () => ref.invalidate(challengesProvider),
                    ),
                  ],
                  _ => [
                    for (var i = 0; i < 3; i++)
                      const Padding(
                        padding: EdgeInsets.only(bottom: AppSpacing.sm),
                        child: SkeletonBox(height: 160),
                      ),
                  ],
                },
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _cards(BuildContext context, List<Challenge> all) {
    final shown = all.where((c) => c.period == _period).toList();
    if (shown.isEmpty) {
      return [
        EmptyState(message: context.l10n.questsEmpty, icon: LucideIcons.target),
      ];
    }
    return staggered([
      for (final c in shown)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: ChallengeCard(
            key: ValueKey(c.id),
            challenge: c,
            onOpen: () => context.push(ChallengesRoutes.challenge(c.id)),
          ),
        ),
    ]);
  }
}

/// The Nile photo with the headline, and the totals card over its bottom.
class _Hero extends StatelessWidget {
  const _Hero({required this.totals});

  final ({int claimed, int total, int xp})? totals;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final onPhoto = context.colors.onPrimary;
    final t = totals;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 56),
          child: ClipRRect(
            borderRadius: AppRadii.xlAll,
            child: SizedBox(
              height: 220,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const AppImage(AppImages.homeHero),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          context.colors.primary.withValues(alpha: 0.1),
                          context.colors.primary.withValues(alpha: 0.7),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.xxxl,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Eyebrow(
                          l10n.questsEyebrow,
                          color: onPhoto.withValues(alpha: 0.85),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          l10n.questsHeadline,
                          style: context.text.headlineMedium?.copyWith(
                            color: onPhoto,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        PositionedDirectional(
          start: AppSpacing.md,
          end: AppSpacing.md,
          bottom: 0,
          child: Semantics(
            label: t == null
                ? null
                : '${l10n.questsClaimedCount}: ${t.claimed}/${t.total}, '
                      '${l10n.questsXp(t.xp)}',
            excludeSemantics: true,
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: AppRadii.xlAll,
                boxShadow: [
                  BoxShadow(
                    color: context.colors.primary.withValues(alpha: 0.12),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(LucideIcons.target, color: context.palette.accentGold),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t == null ? '–' : '${t.claimed} / ${t.total}',
                          style: context.text.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: context.palette.ink,
                          ),
                        ),
                        Text(
                          l10n.questsClaimedCount,
                          style: context.text.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    t == null ? '' : l10n.questsXp(t.xp),
                    style: context.text.titleLarge?.copyWith(
                      color: context.palette.link,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
