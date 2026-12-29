import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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

class TeamQuestPickerScreen extends ConsumerStatefulWidget {
  const TeamQuestPickerScreen({super.key, required this.teamId});

  final String teamId;

  @override
  ConsumerState<TeamQuestPickerScreen> createState() =>
      _TeamQuestPickerScreenState();
}

class _TeamQuestPickerScreenState extends ConsumerState<TeamQuestPickerScreen> {
  String? _startingId;
  String? _errorCode;

  Future<void> _start(Quest quest) async {
    if (_startingId != null) return;
    setState(() {
      _startingId = quest.id;
      _errorCode = null;
    });
    final result = await ref
        .read(teamDetailViewModelProvider(widget.teamId).notifier)
        .startQuest(quest.id);
    if (!mounted) return;
    setState(() => _startingId = null);
    switch (result) {
      case Success():
        context.pushReplacement(TeamRoutes.quest(widget.teamId));
      case Error(:final failure):
        setState(() => _errorCode = failure.code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final quests = ref.watch(teamQuestsProvider);
    return Scaffold(
      appBar: const TeamTopBar(),
      body: SafeArea(
        top: false,
        child: MaxWidthBox(
          child: switch (quests) {
            AsyncData(:final value) => RefreshIndicator(
              onRefresh: () => ref.refresh(teamQuestsProvider.future),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.xl,
                  AppSpacing.screen,
                  AppSpacing.xxl,
                ),
                children: staggered([
                  Text(
                    context.l10n.teamEyebrow,
                    style: context.text.labelMedium?.copyWith(
                      color: context.palette.textSecondary,
                      letterSpacing: 1.8,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    context.l10n.teamQuestPickerHeadline,
                    style: context.text.headlineMedium?.copyWith(
                      color: context.palette.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (_errorCode != null) ...[
                    Text(
                      context.l10n.errorFor(_errorCode!),
                      style: context.text.bodyMedium?.copyWith(
                        color: context.colors.error,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  for (final quest in value) ...[
                    _QuestPickerCard(
                      quest: quest,
                      loading: _startingId == quest.id,
                      onStart: () => _start(quest),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ]),
              ),
            ),
            AsyncError(:final error) => ErrorState(
              message: context.l10n.errorFor(
                error is Failure ? error.code : ErrorCodes.unknown,
              ),
              onRetry: () => ref.invalidate(teamQuestsProvider),
            ),
            _ => const Padding(
              padding: EdgeInsets.all(AppSpacing.screen),
              child: Column(
                children: [
                  SkeletonBox(height: 42),
                  SizedBox(height: AppSpacing.lg),
                  SkeletonBox(height: 220),
                  SizedBox(height: AppSpacing.md),
                  SkeletonBox(height: 220),
                ],
              ),
            ),
          },
        ),
      ),
    );
  }
}

class _QuestPickerCard extends StatelessWidget {
  const _QuestPickerCard({
    required this.quest,
    required this.loading,
    required this.onStart,
  });

  final Quest quest;
  final bool loading;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final languageCode = Localizations.localeOf(context).languageCode;
    final icon = TeamIcon.fromWire(quest.icon);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: AppRadii.xlAll,
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TeamIconTile(icon: icon, size: 58),
          const SizedBox(height: AppSpacing.md),
          Text(
            quest.title(languageCode),
            style: context.text.titleMedium?.copyWith(
              color: context.palette.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            quest.description(languageCode),
            style: context.text.bodyMedium?.copyWith(
              color: context.palette.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: AppRadii.pillAll,
            child: LinearProgressIndicator(
              value: 0,
              minHeight: 4,
              backgroundColor: context.palette.surfaceMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: context.palette.surfaceMuted,
              borderRadius: AppRadii.pillAll,
            ),
            child: Text(
              context.l10n.teamQuestBadgeChip(quest.rewardXp),
              style: context.text.bodySmall?.copyWith(
                color: context.palette.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          PrimaryButton(
            label: context.l10n.teamStartQuest,
            loading: loading,
            onPressed: loading ? null : onStart,
          ),
        ],
      ),
    );
  }
}
