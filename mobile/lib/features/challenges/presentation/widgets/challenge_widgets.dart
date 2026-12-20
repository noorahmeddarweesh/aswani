import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../domain/entities/challenge.dart';

IconData challengeIcon(ChallengeAction a) => switch (a) {
  ChallengeAction.visit => LucideIcons.footprints,
  ChallengeAction.photo => LucideIcons.camera,
  ChallengeAction.review => LucideIcons.pencil,
  ChallengeAction.other => LucideIcons.target,
};

/// "8 hours left", "3 days left", "Less than an hour left", "Ended".
String timeLeft(AppLocalizations l10n, Challenge c, {DateTime? now}) {
  final left = c.endsAt.difference(now ?? DateTime.now());
  if (left.isNegative || c.status == ChallengeStatus.expired) {
    return l10n.questsEnded;
  }
  if (left.inHours < 1) return l10n.questsLessThanHour;
  if (left.inHours < 24) return l10n.questsHoursLeft(left.inHours);
  return l10n.questsDaysLeft(left.inDays);
}

String statusLabel(AppLocalizations l10n, ChallengeStatus s) => switch (s) {
  ChallengeStatus.notStarted => l10n.questsNotStarted,
  ChallengeStatus.inProgress => l10n.questsInProgress,
  ChallengeStatus.completed => l10n.questsCompleted,
  ChallengeStatus.claimed => l10n.questsClaimedStatus,
  ChallengeStatus.expired => l10n.questsEnded,
};

/// A thin progress bar: gold once the challenge is done.
class ChallengeProgressBar extends StatelessWidget {
  const ChallengeProgressBar({
    super.key,
    required this.challenge,
    this.onDark = false,
  });

  final Challenge challenge;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final value = challenge.target == 0
        ? 0.0
        : (challenge.progress / challenge.target).clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: AppRadii.pillAll,
      child: LinearProgressIndicator(
        value: value,
        minHeight: 4,
        backgroundColor: onDark
            ? context.colors.onPrimary.withValues(alpha: 0.2)
            : palette.surfaceMuted,
        color: challenge.isDone ? palette.accentGold : palette.link,
      ),
    );
  }
}

/// One challenge in the list.
class ChallengeCard extends StatelessWidget {
  const ChallengeCard({
    super.key,
    required this.challenge,
    required this.onOpen,
  });

  final Challenge challenge;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final lang = Localizations.localeOf(context).languageCode;
    final c = challenge;
    final done = c.isDone;
    final ended = c.status == ChallengeStatus.expired;
    final actionLabel = switch (c.status) {
      ChallengeStatus.notStarted => l10n.questsStart,
      ChallengeStatus.inProgress => l10n.questsContinue,
      ChallengeStatus.completed => l10n.questsClaim,
      ChallengeStatus.claimed || ChallengeStatus.expired => l10n.questsView,
    };

    return Container(
      decoration: BoxDecoration(
        color: done ? palette.selectedTint : context.colors.surface,
        borderRadius: AppRadii.xlAll,
        border: Border.all(
          color: done ? palette.selectedBorder : palette.border,
        ),
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Opacity(
        opacity: ended ? 0.6 : 1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: c.action == ChallengeAction.photo
                        ? palette.accentGold.withValues(alpha: 0.14)
                        : palette.surfaceMuted,
                    borderRadius: AppRadii.mdAll,
                  ),
                  child: Icon(
                    challengeIcon(c.action),
                    size: 20,
                    color: c.action == ChallengeAction.photo
                        ? palette.accentGold
                        : palette.link,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.title(lang),
                        style: context.text.titleMedium?.copyWith(
                          color: palette.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${l10n.questsXp(c.xp)} · ${timeLeft(l10n, c)}',
                        style: context.text.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (c.status == ChallengeStatus.claimed)
                  Icon(LucideIcons.check, color: palette.ink),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(c.description(lang), style: context.text.bodyMedium),
            if (c.status != ChallengeStatus.notStarted) ...[
              const SizedBox(height: AppSpacing.sm),
              ChallengeProgressBar(challenge: c),
            ],
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.questsProgressLabel(
                      c.progress,
                      c.target,
                      statusLabel(l10n, c.status),
                    ),
                    style: context.text.bodySmall,
                  ),
                ),
                FilledButton.tonal(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    backgroundColor: c.status == ChallengeStatus.completed
                        ? context.colors.primary
                        : palette.surfaceMuted,
                    foregroundColor: c.status == ChallengeStatus.completed
                        ? context.colors.onPrimary
                        : context.colors.primary,
                  ),
                  onPressed: onOpen,
                  child: Text(actionLabel),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
