/// Quiz endpoints (contract v0.4 proposal, Quiz). Returns the JSON `data`
/// objects; the repository maps them.
abstract interface class QuizDataSource {
  /// GET /api/quizzes -> list of quizzes (`best_correct` per user)
  Future<List<Map<String, dynamic>>> getQuizzes();

  /// GET /api/quizzes/summary
  Future<Map<String, dynamic>> getSummary();

  /// GET /api/quizzes/{id} -> quiz + questions (no right answers)
  Future<Map<String, dynamic>> getQuiz(String id);

  /// POST /api/quizzes/{id}/check `{ question_id, option_id }`
  Future<Map<String, dynamic>> check(
    String quizId, {
    required String questionId,
    required String optionId,
  });

  /// POST /api/quizzes/{id}/attempts `{ answers: [{ question_id, option_id }] }`
  Future<Map<String, dynamic>> submit(
    String quizId,
    List<Map<String, String>> answers,
  );
}
