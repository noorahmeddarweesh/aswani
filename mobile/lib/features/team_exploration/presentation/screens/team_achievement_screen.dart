import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/responsive/window_size.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../domain/entities/team.dart';
import '../../team_routes.dart';
import '../viewmodels/team_view_models.dart';
import '../widgets/team_widgets.dart';
import '../../../../shared/widgets/motion.dart';

class TeamAchievementScreen extends ConsumerWidget {
  const TeamAchievementScreen({super.key, required this.teamId, this.extra});

  final String teamId;
  final Object? extra;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (extra is TeamQuestCompletion) {
      final completion = extra! as TeamQuestCompletion;
      return Scaffold(
        appBar: const TeamTopBar(),
        body: SafeArea(
          top: false,
          child: MaxWidthBox(
            child: _AchievementBody(
              teamName: completion.team.name,
              reward: completion.reward,
              teamId: teamId,
            ),
          ),
        ),
      );
    }

    final detail = ref.watch(teamDetailViewModelProvider(teamId));
    return Scaffold(
      appBar: const TeamTopBar(),
      body: SafeArea(
        top: false,
        child: MaxWidthBox(
          child: switch (detail) {
            AsyncData(:final value) => _AchievementBody(
              teamName: value.name,
              reward: const TeamQuestReward(
                teamXp: 300,
                badgeEn: 'Co-op Exploration badge',
                badgeAr: 'شارة الاستكشاف التعاوني',
              ),
              teamId: teamId,
            ),
            AsyncError(:final error) => ErrorState(
              message: context.l10n.errorFor(
                error is Failure ? error.code : ErrorCodes.unknown,
              ),
              onRetry: () =>
                  ref.invalidate(teamDetailViewModelProvider(teamId)),
            ),
            _ => const Padding(
              padding: EdgeInsets.all(AppSpacing.screen),
              child: SkeletonBox(height: 420),
            ),
          },
        ),
      ),
    );
  }
}

class _AchievementBody extends StatelessWidget {
  const _AchievementBody({
    required this.teamName,
    required this.reward,
    required this.teamId,
  });

  final String teamName;
  final TeamQuestReward reward;
  final String teamId;

  @override
  Widget build(BuildContext context) {
    final languageCode = Localizations.localeOf(context).languageCode;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.xxl,
        AppSpacing.screen,
        AppSpacing.xxl,
      ),
      children: staggered([
        Center(
          child: Container(
            width: 150,
            height: 150,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.palette.surfaceMuted,
              border: Border.all(color: context.palette.border, width: 2),
            ),
            child: Icon(
              LucideIcons.trophy,
              size: 64,
              color: context.palette.accentGold,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          context.l10n.teamAchievementEyebrow,
          textAlign: TextAlign.center,
          style: context.text.labelLarge?.copyWith(
            color: context.palette.accentGold,
            letterSpacing: 4,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          context.l10n.teamAchievementHeadline,
          textAlign: TextAlign.center,
          style: context.text.headlineMedium?.copyWith(
            color: context.palette.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          context.l10n.teamAchievementText(
            teamName,
            reward.teamXp,
            reward.badge(languageCode),
          ),
          textAlign: TextAlign.center,
          style: context.text.bodyLarge?.copyWith(
            color: context.palette.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        PrimaryButton(
          label: context.l10n.teamViewTeam,
          onPressed: () => context.go(TeamRoutes.detail(teamId)),
        ),
      ]),
    );
  }
}
