import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/env.dart';
import '../../core/network/api_client.dart';
import 'data/datasources/quiz_datasource.dart';
import 'data/datasources/quiz_mock_datasource.dart';
import 'data/datasources/quiz_remote_datasource.dart';
import 'data/repositories/quiz_repository_impl.dart';
import 'domain/repositories/quiz_repository.dart';

/// The only place that chooses mock or remote for the quiz.
final quizDataSourceProvider = Provider<QuizDataSource>(
  (ref) => Env.useMocks
      ? QuizMockDataSource()
      : QuizRemoteDataSource(ref.watch(apiClientProvider)),
);

final quizRepositoryProvider = Provider<QuizRepository>(
  (ref) => QuizRepositoryImpl(ref.watch(quizDataSourceProvider)),
);
