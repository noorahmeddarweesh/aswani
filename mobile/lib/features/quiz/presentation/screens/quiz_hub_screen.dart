import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/responsive/window_size.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../../shared/widgets/circle_icon_button.dart';
import '../../../../shared/widgets/eyebrow.dart';
import '../../../../shared/widgets/motion.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../gamification/gamification_routes.dart';
import '../../domain/entities/quiz.dart';
import '../../quiz_routes.dart';
import '../viewmodels/quiz_view_models.dart';
import '../widgets/quiz_widgets.dart';

/// "How well do you know Aswan?": progress, the featured quiz, the others
/// and recent results.
class QuizHubScreen extends ConsumerWidget {
  const QuizHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final hub = ref.watch(quizHubProvider);
    final achievements = DiscoveryItem.localHero.route;

    return Scaffold(
      appBar: AppTopBar(
        title: l10n.discoveryQuiz,
        trailing: CircleIconButton(
          icon: LucideIcons.award,
          tooltip: l10n.quizAchievements,
          onPressed: () => context.push(achievements),
        ),
      ),
      body: SafeArea(
        top: false,
        child: MaxWidthBox(
          child: RefreshIndicator(
            onRefresh: () => ref.refresh(quizHubProvider.future),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.xs,
                AppSpacing.screen,
                AppSpacing.xxl,
              ),
              children: [
                Eyebrow(l10n.quizEyebrow),
                const SizedBox(height: AppSpacing.xs),
                Text(l10n.quizHeadline, style: context.text.headlineLarge),
                const SizedBox(height: AppSpacing.lg),
                ...switch (hub) {
                  AsyncData(:final value) => _content(context, value),
                  AsyncError(:final error) => [
                    ErrorState(
                      message: l10n.errorFor(
                        error is Failure ? error.code : ErrorCodes.unknown,
                      ),
                      onRetry: () => ref.invalidate(quizHubProvider),
                    ),
                  ],
                  _ => const [
                    SkeletonBox(height: 56),
                    SizedBox(height: AppSpacing.lg),
                    SkeletonBox(height: 280),
                    SizedBox(height: AppSpacing.lg),
                    SkeletonBox(height: 72),
                    SizedBox(height: AppSpacing.xs),
                    SkeletonBox(height: 72),
                  ],
                },
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context, QuizHub hub) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final s = hub.summary;
    final featured = hub.featured;
    final others = hub.others;

    return staggered([
      StatsRow(
        items: [
          (l10n.quizFraction(s.completed, s.total), l10n.quizCompleted),
          ('${s.pointsEarned}', l10n.quizPoints),
          (l10n.quizFraction(s.bestCorrect, s.bestTotal), l10n.quizBest),
        ],
      ),
      const SizedBox(height: AppSpacing.lg),
      if (featured != null)
        FeaturedQuizCard(
          quiz: featured,
          onTap: () => context.push(QuizRoutes.intro(featured.id)),
        ),
      const SizedBox(height: AppSpacing.lg),
      SectionHeader(
        title: l10n.quizCuriosity,
        actionLabel: others.length > 3 ? l10n.quizAllCategories : null,
        onAction: others.length > 3 ? () => context.push(QuizRoutes.all) : null,
      ),
      Column(
        children: [
          for (final (i, quiz) in others.take(3).indexed) ...[
            if (i > 0) Divider(height: 1, color: context.palette.divider),
            QuizListTile(
              quiz: quiz,
              onTap: () => context.push(QuizRoutes.intro(quiz.id)),
            ),
          ],
        ],
      ),
      const SizedBox(height: AppSpacing.md),
      Material(
        color: context.palette.accentGold.withValues(alpha: 0.12),
        borderRadius: AppRadii.lgAll,
        child: InkWell(
          borderRadius: AppRadii.lgAll,
          onTap: () => context.push(DiscoveryItem.localHero.route),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Icon(LucideIcons.trophy, color: context.palette.accentGold),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.quizAchievements,
                    style: context.text.titleSmall,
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
        ),
      ),
      const SizedBox(height: AppSpacing.xl),
      Semantics(
        header: true,
        child: Text(l10n.quizRecent, style: context.text.headlineSmall),
      ),
      const SizedBox(height: AppSpacing.xs),
      if (s.recent.isEmpty)
        Text(l10n.quizRecentEmpty, style: context.text.bodyMedium)
      else
        for (final r in s.recent)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              LucideIcons.circleCheck,
              color: context.palette.success,
            ),
            title: Text(r.title(lang)),
            trailing: Text(
              l10n.quizFraction(r.correct, r.total),
              style: context.text.titleSmall,
            ),
            onTap: () => context.push(QuizRoutes.intro(r.quizId)),
          ),
    ]);
  }
}
