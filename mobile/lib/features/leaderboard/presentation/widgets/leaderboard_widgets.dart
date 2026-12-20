import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../domain/entities/leaderboard.dart';

String leaderUnit(AppLocalizations l10n, LeaderBoard b) => switch (b) {
  LeaderBoard.explorers => l10n.leaderXp,
  LeaderBoard.contributors => l10n.leaderReputation,
  LeaderBoard.teams => l10n.leaderTeamXp,
};

String leaderSubtitle(AppLocalizations l10n, LeaderBoard b, LeaderEntry e) =>
    switch (b) {
      LeaderBoard.explorers => l10n.leaderExplorerRank(e.explorerRank ?? 1),
      LeaderBoard.contributors => l10n.leaderCommunityRep,
      LeaderBoard.teams => l10n.leaderTeamProgress,
    };

/// The pill chips: Explorers, Contributors, Teams.
class BoardChips extends StatelessWidget {
  const BoardChips({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final LeaderBoard selected;
  final ValueChanged<LeaderBoard> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    String label(LeaderBoard b) => switch (b) {
      LeaderBoard.explorers => l10n.leaderExplorers,
      LeaderBoard.contributors => l10n.leaderContributors,
      LeaderBoard.teams => l10n.leaderTeams,
    };
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        for (final b in LeaderBoard.values)
          Semantics(
            selected: b == selected,
            button: true,
            child: Material(
              color: b == selected
                  ? context.colors.primary
                  : context.colors.surface,
              shape: StadiumBorder(
                side: b == selected
                    ? BorderSide.none
                    : BorderSide(color: palette.border),
              ),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => onChanged(b),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppSpacing.minTouchTarget,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        label(b),
                        style: context.text.labelLarge?.copyWith(
                          color: b == selected
                              ? context.colors.onPrimary
                              : palette.ink,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The first place, under a crown.
class LeaderTopCard extends StatelessWidget {
  const LeaderTopCard({
    super.key,
    required this.board,
    required this.entry,
    required this.onTap,
  });

  final LeaderBoard board;
  final LeaderEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final caption = switch (board) {
      LeaderBoard.explorers => l10n.leaderExplorerRank(entry.explorerRank ?? 1),
      LeaderBoard.contributors => l10n.leaderRepCaption,
      LeaderBoard.teams => l10n.leaderTeamCaption,
    };
    return Semantics(
      button: true,
      label:
          '${entry.name}, #1, ${entry.value} ${leaderUnit(l10n, board)}, '
          '$caption',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.xlAll,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                palette.accentGold.withValues(alpha: 0.14),
                context.colors.surface,
              ],
            ),
            borderRadius: AppRadii.xlAll,
            border: Border.all(
              color: palette.accentGold.withValues(alpha: 0.35),
            ),
          ),
          child: Column(
            children: [
              Icon(LucideIcons.crown, color: palette.accentGold, size: 36),
              const SizedBox(height: AppSpacing.sm),
              Text(entry.name, style: context.text.titleLarge),
              const SizedBox(height: AppSpacing.xs),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '${entry.value}',
                      style: context.text.displaySmall?.copyWith(
                        color: palette.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      leaderUnit(l10n, board),
                      style: context.text.labelMedium?.copyWith(
                        color: palette.accentGold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(caption, style: context.text.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

/// A place on the board; the user's own row is tinted.
class LeaderRow extends StatelessWidget {
  const LeaderRow({
    super.key,
    required this.board,
    required this.entry,
    required this.onTap,
  });

  final LeaderBoard board;
  final LeaderEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final me = entry.isMe;
    return Semantics(
      button: true,
      label:
          '#${entry.rank}, ${entry.name}, ${entry.value} '
          '${leaderUnit(l10n, board)}${me ? ', ${l10n.leaderYou}' : ''}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.xlAll,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            color: me ? palette.selectedTint : context.colors.surface,
            borderRadius: AppRadii.xlAll,
            border: Border.all(
              color: me ? palette.selectedBorder : palette.border,
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: palette.surfaceMuted,
                child: Text(
                  '${entry.rank}',
                  style: context.text.labelLarge?.copyWith(color: palette.link),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.name, style: context.text.titleSmall),
                    Text(
                      leaderSubtitle(l10n, board, entry),
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${entry.value}',
                    style: context.text.titleMedium?.copyWith(
                      color: palette.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(leaderUnit(l10n, board), style: context.text.labelSmall),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
