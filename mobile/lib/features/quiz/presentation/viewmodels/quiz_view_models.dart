import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/result/result.dart';
import '../../domain/entities/quiz.dart';
import '../../quiz_providers.dart';

T _value<T>(Result<T> result) => switch (result) {
  Success(:final value) => value,
  Error(:final failure) => throw failure,
};

/// The hub: progress, the featured quiz, the others, recent results.
final quizHubProvider = FutureProvider.autoDispose<QuizHub>(
  (ref) async => _value(await ref.read(quizRepositoryProvider).getHub()),
);

/// One quiz with its questions (the intro and the play screen).
final quizDetailsProvider = FutureProvider.autoDispose
    .family<QuizDetails, String>(
      (ref, id) async =>
          _value(await ref.read(quizRepositoryProvider).getQuiz(id)),
    );

enum QuizPhase { question, result, review }

/// Code returned when Check is pressed with no answer chosen.
const String kNoAnswerChosen = 'NO_ANSWER';

/// One round of a quiz: the questions, what was chosen and checked, and the
/// result once finished.
class QuizPlayState {
  const QuizPlayState({
    required this.details,
    this.index = 0,
    this.selected,
    this.checks = const {},
    this.answers = const {},
    this.busy = false,
    this.result,
    this.phase = QuizPhase.question,
  });

  final QuizDetails details;
  final int index;

  /// The option chosen for the current question (not checked yet).
  final String? selected;

  /// question id -> the server's verdict.
  final Map<String, AnswerCheck> checks;

  /// question id -> chosen option id (checked answers only).
  final Map<String, String> answers;
  final bool busy;
  final QuizResult? result;
  final QuizPhase phase;

  List<QuizQuestion> get questions => details.questions;
  QuizQuestion get question => questions[index];
  AnswerCheck? get check => checks[question.id];
  bool get isLast => index == questions.length - 1;

  QuizPlayState copyWith({
    int? index,
    String? selected,
    bool clearSelected = false,
    Map<String, AnswerCheck>? checks,
    Map<String, String>? answers,
    bool? busy,
    QuizResult? result,
    QuizPhase? phase,
  }) => QuizPlayState(
    details: details,
    index: index ?? this.index,
    selected: clearSelected ? null : (selected ?? this.selected),
    checks: checks ?? this.checks,
    answers: answers ?? this.answers,
    busy: busy ?? this.busy,
    result: result ?? this.result,
    phase: phase ?? this.phase,
  );
}

class QuizPlayViewModel extends AsyncNotifier<QuizPlayState> {
  QuizPlayViewModel(this.quizId);

  final String quizId;

  @override
  Future<QuizPlayState> build() async => QuizPlayState(
    details: _value(await ref.read(quizRepositoryProvider).getQuiz(quizId)),
  );

  QuizPlayState? get _state => state.value;

  /// Chooses an option; ignored once the answer is checked.
  void select(String optionId) {
    final s = _state;
    if (s == null || s.busy || s.check != null) return;
    state = AsyncData(s.copyWith(selected: optionId));
  }

  /// Sends the chosen option for checking. Returns an error code, or null.
  Future<String?> checkAnswer() async {
    final s = _state;
    if (s == null || s.busy || s.check != null) return null;
    final chosen = s.selected;
    if (chosen == null) return kNoAnswerChosen;
    state = AsyncData(s.copyWith(busy: true));
    final result = await ref
        .read(quizRepositoryProvider)
        .check(quizId, questionId: s.question.id, optionId: chosen);
    if (!ref.mounted) return null;
    final now = _state!;
    switch (result) {
      case Success(:final value):
        state = AsyncData(
          now.copyWith(
            busy: false,
            checks: {...now.checks, now.question.id: value},
            answers: {...now.answers, now.question.id: chosen},
          ),
        );
        return null;
      case Error(:final failure):
        state = AsyncData(now.copyWith(busy: false));
        return failure.code;
    }
  }

  /// Next question, or the result after the last one. Returns an error
  /// code, or null.
  Future<String?> next() async {
    final s = _state;
    if (s == null || s.busy || s.check == null) return null;
    if (!s.isLast) {
      state = AsyncData(s.copyWith(index: s.index + 1, clearSelected: true));
      return null;
    }
    state = AsyncData(s.copyWith(busy: true));
    final result = await ref
        .read(quizRepositoryProvider)
        .submit(quizId, s.answers);
    if (!ref.mounted) return null;
    final now = _state!;
    switch (result) {
      case Success(:final value):
        state = AsyncData(
          now.copyWith(busy: false, result: value, phase: QuizPhase.result),
        );
        // The hub's numbers changed.
        ref.invalidate(quizHubProvider);
        return null;
      case Error(:final failure):
        state = AsyncData(now.copyWith(busy: false));
        return failure.code;
    }
  }

  void review() {
    final s = _state;
    if (s?.result == null) return;
    state = AsyncData(s!.copyWith(phase: QuizPhase.review));
  }

  void backToResult() {
    final s = _state;
    if (s?.result == null) return;
    state = AsyncData(s!.copyWith(phase: QuizPhase.result));
  }

  /// A new round of the same quiz.
  void retake() {
    final s = _state;
    if (s == null) return;
    state = AsyncData(QuizPlayState(details: s.details));
  }
}

final quizPlayProvider = AsyncNotifierProvider.autoDispose
    .family<QuizPlayViewModel, QuizPlayState, String>(QuizPlayViewModel.new);
