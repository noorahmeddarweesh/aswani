import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/responsive/window_size.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../quiz_routes.dart';
import '../viewmodels/quiz_view_models.dart';
import '../widgets/quiz_widgets.dart';

/// Every quiz ("All categories").
class QuizAllScreen extends ConsumerWidget {
  const QuizAllScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final hub = ref.watch(quizHubProvider);
    return Scaffold(
      appBar: AppTopBar(title: l10n.quizAllCategories),
      body: SafeArea(
        top: false,
        child: MaxWidthBox(
          child: switch (hub) {
            AsyncData(:final value) => ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.xs,
                AppSpacing.screen,
                AppSpacing.xxl,
              ),
              itemCount: value.quizzes.length,
              separatorBuilder: (_, _) =>
                  Divider(height: 1, color: context.palette.divider),
              itemBuilder: (context, i) {
                final quiz = value.quizzes[i];
                return QuizListTile(
                  quiz: quiz,
                  onTap: () => context.push(QuizRoutes.intro(quiz.id)),
                );
              },
            ),
            AsyncError(:final error) => ErrorState(
              message: l10n.errorFor(
                error is Failure ? error.code : ErrorCodes.unknown,
              ),
              onRetry: () => ref.invalidate(quizHubProvider),
            ),
            _ => const Center(child: CircularProgressIndicator()),
          },
        ),
      ),
    );
  }
}
