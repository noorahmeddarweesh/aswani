import '../../../../core/result/result.dart';
import '../entities/quiz.dart';

abstract interface class QuizRepository {
  /// Summary and every quiz (one screen, two calls).
  Future<Result<QuizHub>> getHub();

  Future<Result<QuizDetails>> getQuiz(String id);

  Future<Result<AnswerCheck>> check(
    String quizId, {
    required String questionId,
    required String optionId,
  });

  /// [answers]: question id -> chosen option id, for every question.
  Future<Result<QuizResult>> submit(String quizId, Map<String, String> answers);
}
