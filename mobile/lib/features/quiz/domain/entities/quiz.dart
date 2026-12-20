/// Picks the Arabic text when the app is in Arabic and the text exists.
String pickText(String lang, String en, String ar) =>
    lang == 'ar' && ar.isNotEmpty ? ar : en;

enum QuizDifficulty {
  easy,
  medium,
  hard;

  static QuizDifficulty fromWire(String? value) => values.firstWhere(
    (d) => d.name == value,
    orElse: () => QuizDifficulty.easy,
  );
}

/// One quiz in the list.
class Quiz {
  const Quiz({
    required this.id,
    required this.titleEn,
    required this.titleAr,
    required this.subtitleEn,
    required this.subtitleAr,
    required this.image,
    required this.questionCount,
    required this.minutes,
    required this.difficulty,
    required this.maxXp,
    this.isFeatured = false,
    this.bestCorrect,
  });

  final String id;
  final String titleEn;
  final String titleAr;
  final String subtitleEn;
  final String subtitleAr;
  final String image;
  final int questionCount;
  final int minutes;
  final QuizDifficulty difficulty;
  final int maxXp;
  final bool isFeatured;

  /// Best number of right answers so far; null when never finished.
  final int? bestCorrect;

  bool get isCompleted => bestCorrect != null;

  String title(String lang) => pickText(lang, titleEn, titleAr);
  String subtitle(String lang) => pickText(lang, subtitleEn, subtitleAr);
}

class QuizOption {
  const QuizOption({
    required this.id,
    required this.textEn,
    required this.textAr,
  });

  final String id;
  final String textEn;
  final String textAr;

  String text(String lang) => pickText(lang, textEn, textAr);
}

class QuizQuestion {
  const QuizQuestion({
    required this.id,
    required this.textEn,
    required this.textAr,
    required this.options,
  });

  final String id;
  final String textEn;
  final String textAr;
  final List<QuizOption> options;

  String text(String lang) => pickText(lang, textEn, textAr);
}

/// A quiz with its questions (without the right answers).
class QuizDetails {
  const QuizDetails({required this.quiz, required this.questions});

  final Quiz quiz;
  final List<QuizQuestion> questions;
}

/// The server's verdict on one answer.
class AnswerCheck {
  const AnswerCheck({
    required this.isCorrect,
    required this.correctOptionId,
    required this.explanationEn,
    required this.explanationAr,
  });

  final bool isCorrect;
  final String correctOptionId;
  final String explanationEn;
  final String explanationAr;

  String explanation(String lang) =>
      pickText(lang, explanationEn, explanationAr);
}

/// What finishing a quiz earned.
class QuizResult {
  const QuizResult({
    required this.correct,
    required this.total,
    required this.scoreXp,
    required this.xpAwarded,
    required this.bestCorrect,
    required this.isNewBest,
  });

  final int correct;
  final int total;

  /// XP this round is worth (20 per right answer).
  final int scoreXp;

  /// XP actually added: only what beats the previous best.
  final int xpAwarded;
  final int bestCorrect;
  final bool isNewBest;

  int get incorrect => total - correct;
}

/// One finished quiz in "Recent results".
class QuizRecent {
  const QuizRecent({
    required this.quizId,
    required this.titleEn,
    required this.titleAr,
    required this.correct,
    required this.total,
    required this.finishedAt,
  });

  final String quizId;
  final String titleEn;
  final String titleAr;
  final int correct;
  final int total;
  final DateTime finishedAt;

  String title(String lang) => pickText(lang, titleEn, titleAr);
}

/// The numbers at the top of the hub.
class QuizSummary {
  const QuizSummary({
    required this.completed,
    required this.total,
    required this.pointsEarned,
    required this.bestCorrect,
    required this.bestTotal,
    this.recent = const [],
  });

  final int completed;
  final int total;
  final int pointsEarned;
  final int bestCorrect;
  final int bestTotal;
  final List<QuizRecent> recent;
}

/// The hub in one value: summary and every quiz.
class QuizHub {
  const QuizHub({required this.summary, required this.quizzes});

  final QuizSummary summary;
  final List<Quiz> quizzes;

  Quiz? get featured =>
      quizzes.where((q) => q.isFeatured).firstOrNull ?? quizzes.firstOrNull;

  /// The quizzes listed under "Follow your curiosity" (not the featured).
  List<Quiz> get others => [
    for (final q in quizzes)
      if (q.id != featured?.id) q,
  ];
}
