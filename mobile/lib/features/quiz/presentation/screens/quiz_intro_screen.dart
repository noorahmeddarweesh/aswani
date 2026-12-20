import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/responsive/window_size.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../../shared/widgets/eyebrow.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../domain/entities/quiz.dart';
import '../../quiz_routes.dart';
import '../viewmodels/quiz_view_models.dart';
import '../widgets/quiz_widgets.dart';

/// One quiz before it starts: what it is, how long, how many XP.
class QuizIntroScreen extends ConsumerWidget {
  const QuizIntroScreen({super.key, required this.quizId});

  final String quizId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final details = ref.watch(quizDetailsProvider(quizId));
    return Scaffold(
      appBar: AppTopBar(title: l10n.discoveryQuiz),
      body: SafeArea(
        top: false,
        child: MaxWidthBox(
          child: switch (details) {
            AsyncData(:final value) => _Intro(quiz: value.quiz),
            AsyncError(:final error) => ErrorState(
              message: l10n.errorFor(
                error is Failure ? error.code : ErrorCodes.unknown,
              ),
              onRetry: () => ref.invalidate(quizDetailsProvider(quizId)),
            ),
            _ => const Padding(
              padding: AppSpacing.screenPadding,
              child: Column(
                children: [
                  SkeletonBox(height: 240),
                  SizedBox(height: AppSpacing.lg),
                  SkeletonBox(height: 32),
                  SizedBox(height: AppSpacing.md),
                  SkeletonBox(height: 72),
                ],
              ),
            ),
          },
        ),
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro({required this.quiz});

  final Quiz quiz;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;

    Widget fact(IconData icon, String label) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.md,
          horizontal: AppSpacing.xxs,
        ),
        decoration: BoxDecoration(
          color: context.palette.surfaceMuted,
          borderRadius: AppRadii.lgAll,
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: context.palette.link),
            const SizedBox(height: AppSpacing.xs),
            Text(
              label,
              textAlign: TextAlign.center,
              style: context.text.bodySmall?.copyWith(
                color: context.palette.ink,
              ),
            ),
          ],
        ),
      ),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.xs,
        AppSpacing.screen,
        AppSpacing.xxl,
      ),
      children: [
        AspectRatio(
          aspectRatio: 4 / 3,
          child: AppImage(quiz.image, borderRadius: AppRadii.xlAll),
        ),
        const SizedBox(height: AppSpacing.lg),
        Eyebrow(l10n.quizIntroEyebrow),
        const SizedBox(height: AppSpacing.xs),
        Text(quiz.title(lang), style: context.text.headlineLarge),
        const SizedBox(height: AppSpacing.xs),
        Text(quiz.subtitle(lang), style: context.text.bodyLarge),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            fact(LucideIcons.bookOpen, l10n.quizQuestions(quiz.questionCount)),
            const SizedBox(width: AppSpacing.xs),
            fact(LucideIcons.clock, l10n.quizMinutes(quiz.minutes)),
            const SizedBox(width: AppSpacing.xs),
            fact(LucideIcons.sparkles, difficultyLabel(l10n, quiz.difficulty)),
            const SizedBox(width: AppSpacing.xs),
            fact(LucideIcons.star, l10n.quizUpToXp(quiz.maxXp)),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: context.palette.selectedTint,
            borderRadius: AppRadii.lgAll,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(LucideIcons.bookOpen, size: 20, color: context.palette.link),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(l10n.quizIntroNote, style: context.text.bodyMedium),
              ),
            ],
          ),
        ),
        if (quiz.bestCorrect case final best?) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.quizBestSoFar(best, quiz.questionCount),
            style: context.text.titleSmall?.copyWith(
              color: context.palette.success,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        PrimaryButton(
          label: l10n.quizStart,
          showArrow: true,
          onPressed: () => context.push(QuizRoutes.play(quiz.id)),
        ),
      ],
    );
  }
}
