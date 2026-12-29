import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/responsive/window_size.dart';
import '../../../../core/result/result.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../domain/entities/team.dart';
import '../../team_routes.dart';
import '../viewmodels/team_view_models.dart';
import '../widgets/team_widgets.dart';
import '../../../../shared/widgets/motion.dart';

class TeamQuestScreen extends ConsumerStatefulWidget {
  const TeamQuestScreen({super.key, required this.teamId});

  final String teamId;

  @override
  ConsumerState<TeamQuestScreen> createState() => _TeamQuestScreenState();
}

class _TeamQuestScreenState extends ConsumerState<TeamQuestScreen> {
  bool _simulating = false;
  String? _errorCode;

  Future<void> _simulate() async {
    if (_simulating) return;
    setState(() {
      _simulating = true;
      _errorCode = null;
    });
    final result = await ref
        .read(teamDetailViewModelProvider(widget.teamId).notifier)
        .simulateCompleteQuest();
    if (!mounted) return;
    setState(() => _simulating = false);
    switch (result) {
      case Success(:final value):
        context.pushReplacement(
          TeamRoutes.achievement(widget.teamId),
          extra: value,
        );
      case Error(:final failure):
        setState(() => _errorCode = failure.code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final quest = ref.watch(teamActiveQuestProvider(widget.teamId));
    final detail = ref.watch(teamDetailViewModelProvider(widget.teamId));
    return Scaffold(
      appBar: const TeamTopBar(),
      body: SafeArea(
        top: false,
        child: MaxWidthBox(
          child: switch (quest) {
            AsyncData(:final value) => _QuestBody(
              quest: value,
              detail: detail,
              simulating: _simulating,
              errorCode: _errorCode,
              onSimulate: _simulate,
            ),
            AsyncError(:final error) =>
              (error is Failure && error.code == ErrorCodes.noActiveQuest)
                  ? _NoActiveQuest(teamId: widget.teamId)
                  : ErrorState(
                      message: context.l10n.errorFor(
                        error is Failure ? error.code : ErrorCodes.unknown,
                      ),
                      onRetry: () => ref.invalidate(
                        teamActiveQuestProvider(widget.teamId),
                      ),
                    ),
            _ => const Padding(
              padding: EdgeInsets.all(AppSpacing.screen),
              child: Column(
                children: [
                  SkeletonBox(height: 80),
                  SizedBox(height: AppSpacing.lg),
                  SkeletonBox(height: 180),
                  SizedBox(height: AppSpacing.lg),
                  SkeletonBox(height: 70),
                ],
              ),
            ),
          },
        ),
      ),
    );
  }
}

class _NoActiveQuest extends StatelessWidget {
  const _NoActiveQuest({required this.teamId});

  final String teamId;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpacing.screen),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(LucideIcons.target, size: 40),
        const SizedBox(height: AppSpacing.md),
        Text(
          context.l10n.teamNoActiveQuest,
          textAlign: TextAlign.center,
          style: context.text.bodyLarge,
        ),
        const SizedBox(height: AppSpacing.lg),
        PrimaryButton(
          label: context.l10n.teamChooseTeamQuest,
          onPressed: () => context.push(TeamRoutes.quests(teamId)),
        ),
      ],
    ),
  );
}

class _QuestBody extends StatelessWidget {
  const _QuestBody({
    required this.quest,
    required this.detail,
    required this.simulating,
    required this.errorCode,
    required this.onSimulate,
  });

  final TeamQuest quest;
  final AsyncValue<TeamDetail> detail;
  final bool simulating;
  final String? errorCode;
  final VoidCallback onSimulate;

  @override
  Widget build(BuildContext context) {
    final languageCode = Localizations.localeOf(context).languageCode;
    final progress = quest.totalSteps == 0
        ? 0.0
        : quest.completedSteps / quest.totalSteps;
    final isLeader = switch (detail) {
      AsyncData(:final value) => value.myRole == TeamRole.leader,
      _ => false,
    };
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.xl,
        AppSpacing.screen,
        AppSpacing.xxl,
      ),
      children: staggered([
        Text(
          quest.title(languageCode),
          style: context.text.headlineMedium?.copyWith(
            color: context.palette.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: context.palette.link,
            borderRadius: AppRadii.xlAll,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                quest.teamName,
                style: context.text.bodySmall?.copyWith(
                  color: context.colors.onPrimary.withValues(alpha: 0.8),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${quest.completedSteps} / ${quest.totalSteps}',
                style: context.text.displaySmall?.copyWith(
                  color: context.colors.onPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              ClipRRect(
                borderRadius: AppRadii.pillAll,
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: context.colors.onPrimary.withValues(
                    alpha: 0.25,
                  ),
                  color: context.colors.onPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                context.l10n.teamSharedProgress,
                style: context.text.bodyMedium?.copyWith(
                  color: context.colors.onPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        for (final (index, step) in quest.steps.indexed) ...[
          Container(
            constraints: const BoxConstraints(minHeight: 74),
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: AppRadii.lgAll,
              border: Border.all(color: context.palette.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: context.palette.surfaceMuted,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${index + 1}',
                    style: context.text.titleMedium?.copyWith(
                      color: context.palette.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        step.title(languageCode),
                        style: context.text.titleSmall?.copyWith(
                          color: context.palette.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        step.status == TeamQuestStepStatus.completed
                            ? context.l10n.teamStepCompleted
                            : context.l10n.teamStepNotStarted,
                        style: context.text.bodySmall?.copyWith(
                          color: context.palette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        // The notice follows the API flag, so it disappears once visits
        // are verified (contract v0.6, section 8).
        if (quest.simulationOnly) ...[
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: context.palette.surfaceMuted,
              borderRadius: AppRadii.lgAll,
              border: BorderDirectional(
                start: BorderSide(color: context.palette.accentGold, width: 4),
              ),
            ),
            child: Text(
              context.l10n.teamSimulationNotice(quest.rewardXp),
              style: context.text.bodyMedium?.copyWith(
                color: context.palette.textSecondary,
              ),
            ),
          ),
        ],
        if (errorCode != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            context.l10n.errorFor(errorCode!),
            textAlign: TextAlign.center,
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.error,
            ),
          ),
        ],
        if (isLeader) ...[
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(
            label: context.l10n.teamSimulateCompletion,
            loading: simulating,
            onPressed: simulating ? null : onSimulate,
          ),
        ],
      ]),
    );
  }
}
