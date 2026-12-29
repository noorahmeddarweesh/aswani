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
import '../../../../shared/widgets/user_avatar.dart';
import '../../domain/entities/team.dart';
import '../../team_routes.dart';
import '../viewmodels/team_view_models.dart';
import '../widgets/team_widgets.dart';
import '../../../../shared/widgets/motion.dart';

class TeamDetailScreen extends ConsumerStatefulWidget {
  const TeamDetailScreen({super.key, required this.teamId});

  final String teamId;

  @override
  ConsumerState<TeamDetailScreen> createState() => _TeamDetailScreenState();
}

class _TeamDetailScreenState extends ConsumerState<TeamDetailScreen> {
  bool _joining = false;
  String? _joinError;

  Future<void> _join() async {
    if (_joining) return;
    setState(() {
      _joining = true;
      _joinError = null;
    });
    final error = await ref
        .read(teamDetailViewModelProvider(widget.teamId).notifier)
        .join();
    if (!mounted) return;
    setState(() {
      _joining = false;
      _joinError = error;
    });
    if (error == ErrorCodes.alreadyMember) {
      ref.invalidate(teamDetailViewModelProvider(widget.teamId));
    }
    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.errorFor(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(teamDetailViewModelProvider(widget.teamId));
    return Scaffold(
      appBar: const TeamTopBar(),
      body: SafeArea(
        top: false,
        child: MaxWidthBox(
          child: switch (async) {
            AsyncData(:final value) => RefreshIndicator(
              onRefresh: () => ref.refresh(
                teamDetailViewModelProvider(widget.teamId).future,
              ),
              child: _TeamDetailBody(
                team: value,
                joining: _joining,
                joinError: _joinError,
                onJoin: _join,
                onInvite: () => context.push(TeamRoutes.invite(widget.teamId)),
                onQuest: () => context.push(TeamRoutes.quest(widget.teamId)),
                onChooseQuest: () =>
                    context.push(TeamRoutes.quests(widget.teamId)),
              ),
            ),
            AsyncError(:final error) => ErrorState(
              message: context.l10n.errorFor(
                error is Failure ? error.code : ErrorCodes.unknown,
              ),
              onRetry: () =>
                  ref.invalidate(teamDetailViewModelProvider(widget.teamId)),
            ),
            _ => const Padding(
              padding: EdgeInsets.all(AppSpacing.screen),
              child: Column(
                children: [
                  SkeletonBox(height: 190),
                  SizedBox(height: AppSpacing.lg),
                  SkeletonBox(height: 100),
                  SizedBox(height: AppSpacing.lg),
                  SkeletonBox(height: 80),
                ],
              ),
            ),
          },
        ),
      ),
    );
  }
}

class _TeamDetailBody extends StatelessWidget {
  const _TeamDetailBody({
    required this.team,
    required this.joining,
    required this.joinError,
    required this.onJoin,
    required this.onInvite,
    required this.onQuest,
    required this.onChooseQuest,
  });

  final TeamDetail team;
  final bool joining;
  final String? joinError;
  final VoidCallback onJoin;
  final VoidCallback onInvite;
  final VoidCallback onQuest;
  final VoidCallback onChooseQuest;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final languageCode = Localizations.localeOf(context).languageCode;
    final activity = team.activity.indexed.toList()
      ..sort((a, b) {
        final byTime = b.$2.createdAt.compareTo(a.$2.createdAt);
        return byTime != 0 ? byTime : b.$2.id.compareTo(a.$2.id);
      });

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.xl,
        AppSpacing.screen,
        AppSpacing.xxl,
      ),
      children: staggered([
        Column(
          children: [
            TeamIconTile(icon: team.icon, size: 96),
            const SizedBox(height: AppSpacing.md),
            Text(
              team.name,
              textAlign: TextAlign.center,
              style: context.text.headlineMedium?.copyWith(
                color: context.palette.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            if (team.isSample) ...[
              Text(
                l10n.teamSampleAswan,
                textAlign: TextAlign.center,
                style: context.text.bodyMedium?.copyWith(
                  color: context.palette.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
            ],
            Text(
              team.description?.trim().isNotEmpty == true
                  ? team.description!
                  : l10n.teamDefaultDescription,
              textAlign: TextAlign.center,
              style: context.text.bodyMedium?.copyWith(
                color: context.palette.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              team.visibility == TeamVisibility.public
                  ? l10n.teamDetailPublicMembers(team.memberCount)
                  : l10n.teamDetailPrivateMembers(team.memberCount),
              textAlign: TextAlign.center,
              style: context.text.bodyMedium?.copyWith(
                color: context.palette.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        _TeamStats(team: team),
        if (team.myRole == TeamRole.leader) ...[
          const SizedBox(height: AppSpacing.md),
          PrimaryButton(label: l10n.teamInviteMembers, onPressed: onInvite),
        ] else if (!team.isMember) ...[
          const SizedBox(height: AppSpacing.md),
          PrimaryButton(
            label: l10n.teamJoinThisTeam,
            loading: joining,
            onPressed: joining ? null : onJoin,
          ),
        ],
        if (joinError != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.errorFor(joinError!),
            textAlign: TextAlign.center,
            style: context.text.bodySmall?.copyWith(
              color: context.colors.error,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Text(
          l10n.teamMembersHeading,
          style: context.text.titleLarge?.copyWith(
            color: context.palette.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final member in team.members) ...[
          _MemberRow(member: member),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (team.activeQuest != null) ...[
          _TeamPageRow(
            icon: LucideIcons.target,
            title: team.activeQuest!.title(languageCode),
            subtitle: l10n.teamQuestRequirements,
            onTap: onQuest,
          ),
          const SizedBox(height: AppSpacing.sm),
        ] else if (team.myRole == TeamRole.leader) ...[
          _TeamPageRow(
            icon: LucideIcons.target,
            title: l10n.teamChooseQuest,
            onTap: onChooseQuest,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        _TeamPageRow(icon: LucideIcons.trophy, title: l10n.teamContributions),
        const SizedBox(height: AppSpacing.lg),
        Text(
          l10n.teamActivity,
          style: context.text.titleLarge?.copyWith(
            color: context.palette.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final (_, item) in activity)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Text(
              item.message(languageCode),
              style: context.text.bodyMedium?.copyWith(
                color: context.palette.textSecondary,
              ),
            ),
          ),
      ]),
    );
  }
}

class _TeamStats extends StatelessWidget {
  const _TeamStats({required this.team});

  final Team team;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.sm,
      vertical: AppSpacing.md,
    ),
    decoration: BoxDecoration(
      color: context.palette.surfaceMuted,
      borderRadius: AppRadii.xlAll,
    ),
    child: Row(
      children: [
        Expanded(
          child: _StatValue(value: team.teamXp, label: context.l10n.teamStatXp),
        ),
        Container(height: 56, width: 1, color: context.palette.border),
        Expanded(
          child: _StatValue(
            value: team.questsCompleted,
            label: context.l10n.teamStatQuestsComplete,
          ),
        ),
      ],
    ),
  );
}

class _StatValue extends StatelessWidget {
  const _StatValue({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        '$value',
        style: context.text.headlineMedium?.copyWith(
          color: context.palette.ink,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: AppSpacing.xs),
      Text(
        label,
        textAlign: TextAlign.center,
        style: context.text.bodyMedium?.copyWith(color: context.palette.ink),
      ),
    ],
  );
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({required this.member});

  final TeamMember member;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.sm,
    ),
    decoration: BoxDecoration(
      color: context.colors.surface,
      borderRadius: AppRadii.xlAll,
      border: Border.all(color: context.palette.border),
    ),
    child: Row(
      children: [
        UserAvatar(name: member.name, imageUrl: member.avatar, size: 44),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            member.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.titleMedium?.copyWith(
              color: context.palette.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (member.role == TeamRole.leader)
          Tooltip(
            message: context.l10n.teamLeaderBadge,
            child: Icon(
              LucideIcons.crown,
              color: context.palette.ink,
              size: 22,
            ),
          ),
      ],
    ),
  );
}

class _TeamPageRow extends StatelessWidget {
  const _TeamPageRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.surface,
    borderRadius: AppRadii.xlAll,
    child: InkWell(
      borderRadius: AppRadii.xlAll,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 66),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          borderRadius: AppRadii.xlAll,
          border: Border.all(color: context.palette.border),
        ),
        child: Row(
          children: [
            Icon(icon, size: 24, color: context.palette.ink),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.titleSmall?.copyWith(
                      color: context.palette.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      subtitle!,
                      style: context.text.bodySmall?.copyWith(
                        color: context.palette.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: AppSpacing.xs),
              Icon(LucideIcons.chevronRight, color: context.palette.ink),
            ],
          ],
        ),
      ),
    ),
  );
}
