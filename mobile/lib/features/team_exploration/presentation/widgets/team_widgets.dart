import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../domain/entities/team.dart';
import '../../../../shared/widgets/motion.dart';

class TeamTopBar extends StatelessWidget implements PreferredSizeWidget {
  const TeamTopBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) => AppTopBar(
    title: context.l10n.teamTitle,
    trailing: Padding(
      padding: const EdgeInsetsDirectional.only(end: AppSpacing.xs),
      child: Icon(LucideIcons.compass, color: context.palette.ink, size: 22),
    ),
  );
}

IconData teamIconData(TeamIcon icon) => switch (icon) {
  TeamIcon.compass => LucideIcons.compass,
  TeamIcon.landmark => LucideIcons.landmark,
  TeamIcon.users => LucideIcons.users,
  TeamIcon.gem => LucideIcons.gem,
};

String teamIconLabel(BuildContext context, TeamIcon icon) => switch (icon) {
  TeamIcon.compass => context.l10n.teamIconCompass,
  TeamIcon.landmark => context.l10n.teamIconLandmark,
  TeamIcon.users => context.l10n.teamIconUsers,
  TeamIcon.gem => context.l10n.teamIconGem,
};

class TeamIconTile extends StatelessWidget {
  const TeamIconTile({super.key, required this.icon, this.size = 58});

  final TeamIcon icon;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: context.palette.surfaceMuted,
      borderRadius: AppRadii.lgAll,
    ),
    child: Icon(
      teamIconData(icon),
      color: context.palette.link,
      size: size * 0.42,
    ),
  );
}

class TeamCard extends StatelessWidget {
  const TeamCard({
    super.key,
    required this.team,
    required this.onTap,
    this.showProgress = false,
  });

  final Team team;
  final VoidCallback onTap;
  final bool showProgress;

  @override
  Widget build(BuildContext context) {
    final activeQuest = team.activeQuest;
    final progress = activeQuest == null || activeQuest.totalSteps == 0
        ? 0.0
        : (activeQuest.completedSteps / activeQuest.totalSteps).clamp(0.0, 1.0);
    return PressableScale(
      child: Material(
        color: context.colors.surface,
        borderRadius: AppRadii.xlAll,
        child: InkWell(
          borderRadius: AppRadii.xlAll,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              borderRadius: AppRadii.xlAll,
              border: Border.all(color: context.palette.border),
            ),
            child: Row(
              children: [
                TeamIconTile(icon: team.icon, size: 58),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        team.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.titleMedium?.copyWith(
                          color: context.palette.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        team.visibility == TeamVisibility.public
                            ? context.l10n.teamPublicMembers(team.memberCount)
                            : context.l10n.teamPrivateMembers(team.memberCount),
                        style: context.text.bodyMedium?.copyWith(
                          color: context.palette.textSecondary,
                        ),
                      ),
                      if (activeQuest != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          activeQuest.title(
                            Localizations.localeOf(context).languageCode,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.bodySmall?.copyWith(
                            color: context.palette.textSecondary,
                          ),
                        ),
                      ],
                      if (showProgress && activeQuest != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        ClipRRect(
                          borderRadius: AppRadii.pillAll,
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 6,
                            backgroundColor: context.palette.surfaceMuted,
                            color: context.palette.link,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Icon(
                  LucideIcons.chevronRight,
                  color: context.palette.ink,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class TeamQuestRow extends StatelessWidget {
  const TeamQuestRow({super.key, required this.quest, required this.onTap});

  final Quest quest;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final languageCode = Localizations.localeOf(context).languageCode;
    return PressableScale(
      child: Material(
        color: context.colors.surface,
        borderRadius: AppRadii.xlAll,
        child: InkWell(
          borderRadius: AppRadii.xlAll,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 78),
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
                Icon(LucideIcons.target, size: 24, color: context.palette.ink),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        quest.title(languageCode),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.titleSmall?.copyWith(
                          color: context.palette.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        context.l10n.teamQuestSampleMeta(quest.rewardXp),
                        style: context.text.bodySmall?.copyWith(
                          color: context.palette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Icon(LucideIcons.chevronRight, color: context.palette.ink),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showTeamQuestPreview(BuildContext context, Quest quest) {
  final languageCode = Localizations.localeOf(context).languageCode;
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.sm,
          AppSpacing.screen,
          AppSpacing.xl,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                quest.title(languageCode),
                style: context.text.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                quest.description(languageCode),
                style: context.text.bodyMedium?.copyWith(
                  color: context.palette.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                context.l10n.teamQuestSteps,
                style: context.text.titleMedium?.copyWith(
                  color: context.palette.ink,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              for (final (index, step) in quest.steps.indexed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${index + 1}.',
                        style: context.text.bodyMedium?.copyWith(
                          color: context.palette.link,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          step.title(languageCode),
                          style: context.text.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Icon(LucideIcons.sparkles, color: context.palette.accentGold),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    context.l10n.teamQuestReward(quest.rewardXp),
                    style: context.text.titleMedium?.copyWith(
                      color: context.palette.ink,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class DashedTeamBorder extends CustomPainter {
  const DashedTeamBorder(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(AppRadii.xl),
        ),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + 6).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance = end + 4;
      }
    }
  }

  @override
  bool shouldRepaint(DashedTeamBorder oldDelegate) =>
      oldDelegate.color != color;
}
