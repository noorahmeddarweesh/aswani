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
import '../../../../shared/widgets/eyebrow.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../domain/entities/team.dart';
import '../../team_routes.dart';
import '../viewmodels/team_view_models.dart';
import '../widgets/team_widgets.dart';
import '../../../../shared/widgets/motion.dart';

class TeamHubScreen extends ConsumerWidget {
  const TeamHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teams = ref.watch(myTeamsProvider);
    final quests = ref.watch(teamQuestsProvider);
    final l10n = context.l10n;
    return Scaffold(
      appBar: const TeamTopBar(),
      body: SafeArea(
        top: false,
        child: MaxWidthBox(
          child: RefreshIndicator(
            onRefresh: () async {
              await Future.wait([
                ref.refresh(myTeamsProvider.future),
                ref.refresh(teamQuestsProvider.future),
              ]);
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.md,
                AppSpacing.screen,
                AppSpacing.xxl,
              ),
              children: staggered([
                const _TeamHero(),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => context.push(TeamRoutes.create),
                        icon: const Icon(LucideIcons.plus, size: 18),
                        label: Text(l10n.teamCreate),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => context.push(TeamRoutes.find),
                        icon: const Icon(LucideIcons.users, size: 18),
                        label: Text(l10n.teamJoin),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  l10n.teamMyTeams,
                  style: context.text.titleLarge?.copyWith(
                    color: context.palette.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                ..._teamList(context, ref, teams),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  l10n.teamFeaturedQuests,
                  style: context.text.titleLarge?.copyWith(
                    color: context.palette.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                ..._questList(context, ref, quests),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _teamList(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<Team>> teams,
  ) => switch (teams) {
    AsyncData(:final value) when value.isEmpty => [
      _EmptyTeamsCard(message: context.l10n.teamEmpty),
    ],
    AsyncData(:final value) => [
      for (final team in value) ...[
        TeamCard(
          team: team,
          onTap: () => context.push(TeamRoutes.detail(team.id)),
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
    ],
    AsyncError(:final error) => [
      ErrorState(
        message: context.l10n.errorFor(
          error is Failure ? error.code : ErrorCodes.unknown,
        ),
        onRetry: () => ref.invalidate(myTeamsProvider),
      ),
    ],
    _ => const [SkeletonBox(height: 90)],
  };

  List<Widget> _questList(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<Quest>> quests,
  ) => switch (quests) {
    AsyncData(:final value) => [
      for (final quest in value.take(2)) ...[
        TeamQuestRow(
          quest: quest,
          onTap: () => showTeamQuestPreview(context, quest),
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
    ],
    AsyncError(:final error) => [
      ErrorState(
        message: context.l10n.errorFor(
          error is Failure ? error.code : ErrorCodes.unknown,
        ),
        onRetry: () => ref.invalidate(teamQuestsProvider),
      ),
    ],
    _ => const [
      SkeletonBox(height: 78),
      SizedBox(height: AppSpacing.sm),
      SkeletonBox(height: 78),
    ],
  };
}

class _TeamHero extends StatelessWidget {
  const _TeamHero();

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: AppRadii.xlAll,
    child: SizedBox(
      height: 282,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const AppImage(AppImages.homeHero),
          const PhotoScrim(strength: 0.9),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Eyebrow(
                  context.l10n.teamEyebrow,
                  color: context.palette.accentGoldOnDark,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  context.l10n.teamHeroHeadline,
                  style: context.text.headlineMedium?.copyWith(
                    color: context.palette.onBrandSurface,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  context.l10n.teamHeroBody,
                  style: context.text.bodyLarge?.copyWith(
                    color: context.palette.onBrandSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _EmptyTeamsCard extends StatelessWidget {
  const _EmptyTeamsCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: DashedTeamBorder(context.palette.border),
    child: Container(
      constraints: const BoxConstraints(minHeight: 150),
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(LucideIcons.users, size: 34, color: context.palette.link),
          const SizedBox(height: AppSpacing.md),
          Text(
            message,
            textAlign: TextAlign.center,
            style: context.text.bodyMedium?.copyWith(
              color: context.palette.textSecondary,
            ),
          ),
        ],
      ),
    ),
  );
}
