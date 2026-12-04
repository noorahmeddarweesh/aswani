import '../../domain/entities/quiz.dart';

/// JSON shapes of contract v0.4, Quiz (snake_case), and their mapping.
abstract final class QuizDtos {
  static String _s(Map<String, dynamic> j, String key) =>
      j[key] as String? ?? '';

  static Quiz quiz(Map<String, dynamic> j) => Quiz(
    id: j['id'] as String,
    titleEn: _s(j, 'title_en'),
    titleAr: _s(j, 'title_ar'),
    subtitleEn: _s(j, 'subtitle_en'),
    subtitleAr: _s(j, 'subtitle_ar'),
    image: _s(j, 'image'),
    questionCount: j['question_count'] as int? ?? 0,
    minutes: j['minutes'] as int? ?? 1,
    difficulty: QuizDifficulty.fromWire(j['difficulty'] as String?),
    maxXp: j['max_xp'] as int? ?? 0,
    isFeatured: j['is_featured'] as bool? ?? false,
    bestCorrect: j['best_correct'] as int?,
  );

  static QuizDetails details(Map<String, dynamic> j) => QuizDetails(
    quiz: quiz(j),
    questions: [
      for (final q in (j['questions'] as List<dynamic>? ?? const []))
        _question(q as Map<String, dynamic>),
    ],
  );

  static QuizQuestion _question(Map<String, dynamic> j) => QuizQuestion(
    id: j['id'] as String,
    textEn: _s(j, 'text_en'),
    textAr: _s(j, 'text_ar'),
    options: [
      for (final o in (j['options'] as List<dynamic>? ?? const []))
        QuizOption(
          id: (o as Map<String, dynamic>)['id'] as String,
          textEn: _s(o, 'text_en'),
          textAr: _s(o, 'text_ar'),
        ),
    ],
  );

  static AnswerCheck check(Map<String, dynamic> j) => AnswerCheck(
    isCorrect: j['is_correct'] as bool,
    correctOptionId: j['correct_option_id'] as String,
    explanationEn: _s(j, 'explanation_en'),
    explanationAr: _s(j, 'explanation_ar'),
  );

  static QuizResult result(Map<String, dynamic> j) => QuizResult(
    correct: j['correct'] as int,
    total: j['total'] as int,
    scoreXp: j['score_xp'] as int? ?? 0,
    xpAwarded: j['xp_awarded'] as int? ?? 0,
    bestCorrect: j['best_correct'] as int? ?? j['correct'] as int,
    isNewBest: j['is_new_best'] as bool? ?? false,
  );

  static QuizSummary summary(Map<String, dynamic> j) => QuizSummary(
    completed: j['completed'] as int? ?? 0,
    total: j['total'] as int? ?? 0,
    pointsEarned: j['points_earned'] as int? ?? 0,
    bestCorrect: j['best_correct'] as int? ?? 0,
    bestTotal: j['best_total'] as int? ?? 0,
    recent: [
      for (final r in (j['recent'] as List<dynamic>? ?? const []))
        QuizRecent(
          quizId: (r as Map<String, dynamic>)['quiz_id'] as String,
          titleEn: _s(r, 'title_en'),
          titleAr: _s(r, 'title_ar'),
          correct: r['correct'] as int? ?? 0,
          total: r['total'] as int? ?? 0,
          finishedAt:
              DateTime.tryParse(r['finished_at'] as String? ?? '') ??
              DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
        ),
    ],
  );
}
