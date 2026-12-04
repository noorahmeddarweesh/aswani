import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import 'quiz_datasource.dart';

/// Quiz endpoints of the real API (contract v0.4, Quiz).
class QuizRemoteDataSource implements QuizDataSource {
  QuizRemoteDataSource(this._client);

  final Dio _client;

  Map<String, dynamic> _data(Response<Map<String, dynamic>> r) =>
      r.data!['data'] as Map<String, dynamic>;

  @override
  Future<List<Map<String, dynamic>>> getQuizzes() => apiCall(() async {
    final r = await _client.get<Map<String, dynamic>>('/quizzes');
    return [
      for (final e in r.data!['data'] as List<dynamic>)
        e as Map<String, dynamic>,
    ];
  });

  @override
  Future<Map<String, dynamic>> getSummary() => apiCall(
    () async =>
        _data(await _client.get<Map<String, dynamic>>('/quizzes/summary')),
  );

  @override
  Future<Map<String, dynamic>> getQuiz(String id) => apiCall(
    () async => _data(await _client.get<Map<String, dynamic>>('/quizzes/$id')),
  );

  @override
  Future<Map<String, dynamic>> check(
    String quizId, {
    required String questionId,
    required String optionId,
  }) => apiCall(
    () async => _data(
      await _client.post<Map<String, dynamic>>(
        '/quizzes/$quizId/check',
        data: {'question_id': questionId, 'option_id': optionId},
      ),
    ),
  );

  @override
  Future<Map<String, dynamic>> submit(
    String quizId,
    List<Map<String, String>> answers,
  ) => apiCall(
    () async => _data(
      await _client.post<Map<String, dynamic>>(
        '/quizzes/$quizId/attempts',
        data: {'answers': answers},
      ),
    ),
  );
}
