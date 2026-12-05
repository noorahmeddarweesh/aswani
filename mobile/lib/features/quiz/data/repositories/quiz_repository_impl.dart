import '../../../../core/result/guard.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/quiz.dart';
import '../../domain/repositories/quiz_repository.dart';
import '../datasources/quiz_datasource.dart';
import '../models/quiz_dtos.dart';

class QuizRepositoryImpl implements QuizRepository {
  QuizRepositoryImpl(this._source);

  final QuizDataSource _source;

  @override
  Future<Result<QuizHub>> getHub() => guard(() async {
    // Future.wait rethrows the first error as it is (a record's `.wait`
    // would wrap it, and guard would report UNKNOWN instead of the code).
    final both = await Future.wait<Object>([
      _source.getSummary(),
      _source.getQuizzes(),
    ]);
    final summary = both[0] as Map<String, dynamic>;
    final quizzes = both[1] as List<Map<String, dynamic>>;
    return QuizHub(
      summary: QuizDtos.summary(summary),
      quizzes: [for (final q in quizzes) QuizDtos.quiz(q)],
    );
  });

  @override
  Future<Result<QuizDetails>> getQuiz(String id) =>
      guard(() async => QuizDtos.details(await _source.getQuiz(id)));

  @override
  Future<Result<AnswerCheck>> check(
    String quizId, {
    required String questionId,
    required String optionId,
  }) => guard(
    () async => QuizDtos.check(
      await _source.check(quizId, questionId: questionId, optionId: optionId),
    ),
  );

  @override
  Future<Result<QuizResult>> submit(
    String quizId,
    Map<String, String> answers,
  ) => guard(
    () async => QuizDtos.result(
      await _source.submit(quizId, [
        for (final e in answers.entries)
          {'question_id': e.key, 'option_id': e.value},
      ]),
    ),
  );
}
