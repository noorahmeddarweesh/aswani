import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/responsive/window_size.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../../shared/widgets/confirm_sheet.dart';
import '../../../../shared/widgets/eyebrow.dart';
import '../../../../shared/widgets/motion.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../domain/entities/quiz.dart';
import '../../quiz_routes.dart';
import '../viewmodels/quiz_view_models.dart';
import '../widgets/quiz_widgets.dart';

/// A round of a quiz: the questions one by one, then the result, then the
/// review of every answer.
class QuizPlayScreen extends ConsumerWidget {
  const QuizPlayScreen({super.key, required this.quizId});

  final String quizId;

  void _snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _message(BuildContext context, String code) => code == kNoAnswerChosen
      ? context.l10n.quizChooseFirst
      : context.l10n.errorFor(code);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final async = ref.watch(quizPlayProvider(quizId));
    final vm = ref.read(quizPlayProvider(quizId).notifier);
    final playing =
        async.value?.phase == QuizPhase.question &&
        async.value!.answers.isNotEmpty;

    void back() =>
        context.canPop() ? context.pop() : context.go(QuizRoutes.hub);

    Future<void> leave() async {
      if (!playing) {
        back();
        return;
      }
      final ok = await showConfirmSheet(
        context,
        title: l10n.quizLeaveTitle,
        message: l10n.quizLeaveBody,
        confirmLabel: l10n.quizLeaveConfirm,
        icon: LucideIcons.logOut,
      );
      if (ok && context.mounted) back();
    }

    return PopScope(
      canPop: !playing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) leave();
      },
      child: Scaffold(
        appBar: AppTopBar(title: l10n.discoveryQuiz, onBack: leave),
        body: SafeArea(
          top: false,
          child: MaxWidthBox(
            child: switch (async) {
              AsyncData(:final value) => AnimatedSwitcher(
                duration: AppMotion.reduced(context)
                    ? Duration.zero
                    : AppMotion.medium,
                child: switch (value.phase) {
                  QuizPhase.question => _Question(
                    key: ValueKey('q${value.index}'),
                    state: value,
                    onSelect: vm.select,
                    onCheck: () async {
                      final error = await vm.checkAnswer();
                      if (error != null && context.mounted) {
                        _snack(context, _message(context, error));
                      }
                    },
                    onNext: () async {
                      final error = await vm.next();
                      if (error != null && context.mounted) {
                        _snack(context, _message(context, error));
                      }
                    },
                  ),
                  QuizPhase.result => _Result(
                    key: const ValueKey('result'),
                    state: value,
                    onReview: vm.review,
                    onRetake: vm.retake,
                    onDone: () => context.go(QuizRoutes.hub),
                  ),
                  QuizPhase.review => _Review(
                    key: const ValueKey('review'),
                    state: value,
                    onBack: vm.backToResult,
                  ),
                },
              ),
              AsyncError(:final error) => ErrorState(
                message: l10n.errorFor(
                  error is Failure ? error.code : ErrorCodes.unknown,
                ),
                onRetry: () => ref.invalidate(quizPlayProvider(quizId)),
              ),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
        ),
      ),
    );
  }
}

List<String> _letters(BuildContext context) =>
    context.l10n.quizLetters.split(',');

class _Question extends StatelessWidget {
  const _Question({
    super.key,
    required this.state,
    required this.onSelect,
    required this.onCheck,
    required this.onNext,
  });

  final QuizPlayState state;
  final ValueChanged<String> onSelect;
  final VoidCallback onCheck;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final q = state.question;
    final check = state.check;
    final letters = _letters(context);
    final total = state.questions.length;

    OptionLook lookOf(QuizOption o) {
      if (check == null) {
        return o.id == state.selected ? OptionLook.selected : OptionLook.idle;
      }
      if (o.id == check.correctOptionId) return OptionLook.right;
      if (o.id == state.answers[q.id]) return OptionLook.wrong;
      return OptionLook.dimmed;
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.xs,
        AppSpacing.screen,
        AppSpacing.xxl,
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                state.details.quiz.title(lang),
                style: context.text.bodySmall?.copyWith(
                  color: context.palette.link,
                ),
              ),
            ),
            Text(
              '${state.index + 1} / $total',
              style: context.text.labelLarge?.copyWith(
                color: context.palette.ink,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        ClipRRect(
          borderRadius: AppRadii.pillAll,
          child: LinearProgressIndicator(
            value: (state.index + (check == null ? 0 : 1)) / total,
            minHeight: 4,
            backgroundColor: context.palette.surfaceMuted,
            color: context.palette.link,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Eyebrow(l10n.quizTakeYourTime),
        const SizedBox(height: AppSpacing.xs),
        Semantics(
          header: true,
          child: Text(q.text(lang), style: context.text.headlineMedium),
        ),
        const SizedBox(height: AppSpacing.lg),
        for (final (i, o) in q.options.indexed) ...[
          AnswerOption(
            letter: i < letters.length ? letters[i] : '${i + 1}',
            text: o.text(lang),
            look: lookOf(o),
            onTap: check == null && !state.busy
                ? () {
                    Haptics.selection();
                    onSelect(o.id);
                  }
                : null,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (check != null) ...[
          const SizedBox(height: AppSpacing.xs),
          FadeSlideIn(
            child: AnswerFeedback(
              correct: check.isCorrect,
              explanation: check.explanation(lang),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        if (check == null)
          PrimaryButton(
            label: l10n.quizCheck,
            loading: state.busy,
            // Disabled until an answer is chosen.
            onPressed: state.selected == null ? null : onCheck,
          )
        else
          PrimaryButton(
            label: state.isLast ? l10n.quizSeeResults : l10n.quizNext,
            loading: state.busy,
            onPressed: onNext,
          ),
      ],
    );
  }
}

class _Result extends StatelessWidget {
  const _Result({
    super.key,
    required this.state,
    required this.onReview,
    required this.onRetake,
    required this.onDone,
  });

  final QuizPlayState state;
  final VoidCallback onReview;
  final VoidCallback onRetake;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final r = state.result!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.lg,
        AppSpacing.screen,
        AppSpacing.xxl,
      ),
      children: [
        Center(child: ScoreBadge(label: l10n.quizFraction(r.correct, r.total))),
        const SizedBox(height: AppSpacing.lg),
        Eyebrow(l10n.quizResultEyebrow, textAlign: TextAlign.center),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.quizResultHeadline,
          textAlign: TextAlign.center,
          style: context.text.headlineLarge,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.quizResultDone(state.details.quiz.title(lang)),
          textAlign: TextAlign.center,
          style: context.text.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.lg),
        Divider(color: context.palette.divider),
        const SizedBox(height: AppSpacing.sm),
        StatsRow(
          items: [
            ('${r.correct}', l10n.quizCorrect),
            ('${r.incorrect}', l10n.quizIncorrect),
            ('${r.scoreXp}', l10n.quizScoreXp),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Divider(color: context.palette.divider),
        const SizedBox(height: AppSpacing.md),
        if (r.xpAwarded > 0)
          Text(
            l10n.quizXpAwarded(r.xpAwarded),
            textAlign: TextAlign.center,
            style: context.text.titleSmall?.copyWith(
              color: context.palette.success,
            ),
          ),
        Text(
          l10n.quizBestRule,
          textAlign: TextAlign.center,
          style: context.text.bodySmall,
        ),
        const SizedBox(height: AppSpacing.lg),
        PrimaryButton(label: l10n.quizReview, onPressed: onReview),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(AppSpacing.buttonHeight),
          ),
          onPressed: onRetake,
          child: Text(l10n.quizRetake),
        ),
        const SizedBox(height: AppSpacing.xs),
        TextButton(onPressed: onDone, child: Text(l10n.quizBackToQuizzes)),
      ],
    );
  }
}

class _Review extends StatelessWidget {
  const _Review({super.key, required this.state, required this.onBack});

  final QuizPlayState state;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;

    String optionText(QuizQuestion q, String? id) =>
        q.options.where((o) => o.id == id).firstOrNull?.text(lang) ?? '';

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.xs,
        AppSpacing.screen,
        AppSpacing.xxl,
      ),
      children: [
        Eyebrow(l10n.quizReviewEyebrow),
        const SizedBox(height: AppSpacing.xs),
        Text(l10n.quizReviewHeadline, style: context.text.headlineLarge),
        const SizedBox(height: AppSpacing.lg),
        for (final (i, q) in state.questions.indexed) ...[
          Container(
            padding: const EdgeInsetsDirectional.only(start: AppSpacing.md),
            decoration: BoxDecoration(
              border: BorderDirectional(
                start: BorderSide(color: context.palette.accentGold, width: 2),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Eyebrow(l10n.quizQuestionN(i + 1)),
                const SizedBox(height: AppSpacing.xxs),
                Text(q.text(lang), style: context.text.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.quizYourAnswer(optionText(q, state.answers[q.id])),
                  style: context.text.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Row(
                  children: [
                    Icon(
                      LucideIcons.check,
                      size: 16,
                      color: context.palette.link,
                    ),
                    const SizedBox(width: AppSpacing.xxs),
                    Expanded(
                      child: Text(
                        l10n.quizRightAnswer(
                          optionText(q, state.checks[q.id]?.correctOptionId),
                        ),
                        style: context.text.bodyMedium?.copyWith(
                          color: context.palette.link,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  state.checks[q.id]?.explanation(lang) ?? '',
                  style: context.text.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        PrimaryButton(label: l10n.quizBackToResults, onPressed: onBack),
      ],
    );
  }
}
