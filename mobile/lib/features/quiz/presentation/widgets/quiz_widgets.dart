import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/eyebrow.dart';
import '../../../../shared/widgets/motion.dart';
import '../../domain/entities/quiz.dart';

String difficultyLabel(AppLocalizations l10n, QuizDifficulty d) => switch (d) {
  QuizDifficulty.easy => l10n.quizEasy,
  QuizDifficulty.medium => l10n.quizMedium,
  QuizDifficulty.hard => l10n.quizHard,
};

/// "3 questions · Easy".
String quizMeta(AppLocalizations l10n, Quiz quiz) =>
    '${l10n.quizQuestions(quiz.questionCount)} · '
    '${difficultyLabel(l10n, quiz.difficulty)}';

/// Three numbers side by side with thin dividers between them.
class StatsRow extends StatelessWidget {
  const StatsRow({super.key, required this.items});

  /// (value, label).
  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              VerticalDivider(width: 1, color: context.palette.divider),
            Expanded(
              child: Semantics(
                label: '${items[i].$2}: ${items[i].$1}',
                excludeSemantics: true,
                child: Column(
                  children: [
                    Text(
                      items[i].$1,
                      style: context.text.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: context.palette.ink,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      items[i].$2,
                      textAlign: TextAlign.center,
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The big photo card of the featured quiz.
class FeaturedQuizCard extends StatelessWidget {
  const FeaturedQuizCard({super.key, required this.quiz, required this.onTap});

  final Quiz quiz;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final onPhoto = context.palette.onBrandSurface;
    return PressableScale(
      child: Semantics(
        button: true,
        child: ClipRRect(
          borderRadius: AppRadii.xlAll,
          child: SizedBox(
            height: 280,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AppImage(quiz.image),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        context.colors.primary.withValues(alpha: 0.05),
                        context.colors.primary.withValues(alpha: 0.85),
                      ],
                    ),
                  ),
                ),
                Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    onTap: onTap,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Eyebrow(
                            l10n.quizFeaturedEyebrow(quiz.questionCount),
                            color: context.palette.accentGoldOnDark,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            quiz.title(lang),
                            style: context.text.headlineLarge?.copyWith(
                              color: onPhoto,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            quiz.subtitle(lang),
                            style: context.text.bodyMedium?.copyWith(
                              color: onPhoto.withValues(alpha: 0.85),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Divider(color: onPhoto.withValues(alpha: 0.3)),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  l10n.quizSeeWhatYouKnow,
                                  style: context.text.bodyMedium?.copyWith(
                                    color: onPhoto,
                                  ),
                                ),
                              ),
                              Icon(
                                LucideIcons.arrowRightDir,
                                size: 18,
                                color: onPhoto,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A row of "Follow your curiosity": photo, title, subtitle, meta.
class QuizListTile extends StatelessWidget {
  const QuizListTile({super.key, required this.quiz, required this.onTap});

  final Quiz quiz;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadii.lgAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 64,
              child: AppImage(quiz.image, borderRadius: AppRadii.lgAll),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    quiz.title(lang),
                    style: context.text.titleMedium?.copyWith(
                      color: context.palette.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(quiz.subtitle(lang), style: context.text.bodySmall),
                  const SizedBox(height: 2),
                  Text(
                    quizMeta(l10n, quiz),
                    style: context.text.bodySmall?.copyWith(
                      color: context.palette.link,
                    ),
                  ),
                ],
              ),
            ),
            if (quiz.bestCorrect case final best?)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: AppSpacing.xs),
                child: Text(
                  l10n.quizFraction(best, quiz.questionCount),
                  style: context.text.labelLarge?.copyWith(
                    color: context.palette.success,
                  ),
                ),
              ),
            Icon(
              LucideIcons.chevronRightDir,
              size: 20,
              color: context.palette.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

/// How an answer option looks.
enum OptionLook { idle, selected, right, wrong, dimmed }

/// One answer: a letter tile, the text and, once checked, a mark.
class AnswerOption extends StatelessWidget {
  const AnswerOption({
    super.key,
    required this.letter,
    required this.text,
    required this.look,
    this.onTap,
  });

  final String letter;
  final String text;
  final OptionLook look;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final (
      Color fill,
      Color border,
      Color tile,
      Color tileText,
    ) = switch (look) {
      OptionLook.selected || OptionLook.right => (
        palette.selectedTint,
        palette.link,
        palette.link,
        context.colors.onPrimary,
      ),
      OptionLook.wrong => (
        palette.accentGold.withValues(alpha: 0.10),
        palette.accentGold,
        palette.link,
        context.colors.onPrimary,
      ),
      OptionLook.idle || OptionLook.dimmed => (
        context.colors.surface,
        palette.border,
        palette.surfaceMuted,
        palette.ink,
      ),
    };
    final mark = switch (look) {
      OptionLook.right => Icon(LucideIcons.check, color: palette.ink, size: 20),
      OptionLook.wrong => Icon(
        LucideIcons.circleDot,
        color: palette.link,
        size: 20,
      ),
      OptionLook.selected => Icon(
        LucideIcons.circleDot,
        color: palette.link,
        size: 20,
      ),
      _ => null,
    };

    return Semantics(
      button: onTap != null,
      selected: look == OptionLook.selected || look == OptionLook.wrong,
      label: [
        letter,
        text,
        if (look == OptionLook.right) l10n.quizRightLabel,
        if (look == OptionLook.wrong) l10n.quizYourLabel,
      ].join(', '),
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: AppRadii.lgAll,
          border: Border.all(
            color: border,
            width: look == OptionLook.idle || look == OptionLook.dimmed
                ? 1
                : 1.5,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: AppRadii.lgAll,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: tile,
                        borderRadius: AppRadii.smAll,
                      ),
                      child: Text(
                        letter,
                        style: context.text.labelLarge?.copyWith(
                          color: tileText,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        text,
                        style: context.text.bodyLarge?.copyWith(
                          color: palette.ink,
                        ),
                      ),
                    ),
                    if (mark != null) ...[
                      const SizedBox(width: AppSpacing.xs),
                      mark,
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The explanation box after Check, with a coloured start edge.
class AnswerFeedback extends StatelessWidget {
  const AnswerFeedback({
    super.key,
    required this.correct,
    required this.explanation,
  });

  final bool correct;
  final String explanation;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: correct
              ? palette.selectedTint
              : palette.accentGold.withValues(alpha: 0.10),
          borderRadius: AppRadii.mdAll,
          border: BorderDirectional(
            start: BorderSide(color: palette.link, width: 3),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              correct ? l10n.quizCorrectTitle : l10n.quizWrongTitle,
              style: context.text.titleSmall?.copyWith(color: palette.link),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(explanation, style: context.text.bodyMedium),
          ],
        ),
      ),
    );
  }
}

/// The arched navy badge with a trophy and the score.
class ScoreBadge extends StatelessWidget {
  const ScoreBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final gold = context.palette.accentGold;
    const arch = BorderRadius.only(
      topLeft: Radius.circular(64),
      topRight: Radius.circular(64),
      bottomLeft: Radius.circular(AppRadii.xl),
      bottomRight: Radius.circular(AppRadii.xl),
    );
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: gold.withValues(alpha: 0.15),
        borderRadius: arch,
      ),
      child: Container(
        width: 132,
        height: 140,
        decoration: BoxDecoration(
          color: context.colors.primary,
          borderRadius: arch,
          border: Border.all(color: gold, width: 2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(LucideIcons.trophy, color: gold, size: 32),
            const SizedBox(height: AppSpacing.xs),
            Text(
              label,
              style: context.text.headlineLarge?.copyWith(
                color: gold,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
