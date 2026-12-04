import 'dart:async';

import 'package:aswani/core/config/app_settings.dart';
import 'package:aswani/core/errors/failure.dart';
import 'package:aswani/core/result/result.dart';
import 'package:aswani/core/router/app_router.dart';
import 'package:aswani/core/session/session_controller.dart';
import 'package:aswani/features/quiz/data/datasources/quiz_mock_datasource.dart';
import 'package:aswani/features/quiz/data/datasources/quiz_remote_datasource.dart';
import 'package:aswani/features/quiz/data/repositories/quiz_repository_impl.dart';
import 'package:aswani/features/quiz/domain/entities/quiz.dart';
import 'package:aswani/features/quiz/presentation/screens/quiz_hub_screen.dart';
import 'package:aswani/features/quiz/presentation/screens/quiz_play_screen.dart';
import 'package:aswani/features/quiz/presentation/viewmodels/quiz_view_models.dart';
import 'package:aswani/features/quiz/quiz_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/pump_app.dart';

T _ok<T>(Result<T> r) => (r as Success<T>).value;

/// The right option of every question of [quizId], read from the mock's
/// own checks (the app never gets them in advance).
Future<Map<String, String>> _rightAnswers(
  QuizRepositoryImpl repo,
  String quizId,
) async {
  final details = _ok(await repo.getQuiz(quizId));
  return {
    for (final q in details.questions)
      q.id: _ok(
        await repo.check(
          quizId,
          questionId: q.id,
          optionId: q.options.first.id,
        ),
      ).correctOptionId,
  };
}

Future<(ProviderContainer, GoRouter)> _signedIn(WidgetTester tester) async {
  final container = await pumpApp(tester);
  container
      .read(sessionProvider.notifier)
      .signedIn(
        const Session(
          userId: 'u_1',
          displayName: 'Laila Hassan',
          hasPreferences: true,
        ),
      );
  await tester.pumpAndSettle();
  final router = container.read(appRouterProvider)..go('/home');
  await tester.pumpAndSettle();
  return (container, router);
}

Finder _inPlay(Finder f) =>
    find.descendant(of: find.byType(QuizPlayScreen), matching: f);

Future<void> _scrollTo(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(
    f,
    200,
    scrollable: find
        .descendant(
          of: find.byType(QuizPlayScreen),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
}

void main() {
  group('rules (mock, as the contract says)', () {
    late QuizRepositoryImpl repo;
    setUp(
      () => repo = QuizRepositoryImpl(QuizMockDataSource(delay: Duration.zero)),
    );

    test('six quizzes of three questions; the hub starts at zero', () async {
      final hub = _ok(await repo.getHub());
      expect(hub.quizzes, hasLength(6));
      expect(hub.featured!.id, 'nile_history');
      expect(hub.others, hasLength(5));
      expect(hub.summary.completed, 0);
      expect(hub.summary.pointsEarned, 0);
      expect(hub.quizzes.every((q) => q.maxXp == 60), isTrue);
    });

    test('the right answers are not sent with the questions', () async {
      final source = QuizMockDataSource(delay: Duration.zero);
      final json = await source.getQuiz('history');
      final question = (json['questions'] as List).first as Map;
      expect(question.keys.any((k) => '$k'.startsWith('_')), isFalse);
      expect(question.containsKey('correct_option_id'), isFalse);
    });

    test('check: verdict, right option and explanation', () async {
      final check = _ok(
        await repo.check('history', questionId: 'hi1', optionId: 'hi1_a'),
      );
      expect(check.isCorrect, isTrue);
      expect(check.explanation('ar'), contains('النيل'));
      final wrong = _ok(
        await repo.check('history', questionId: 'hi2', optionId: 'hi2_a'),
      );
      expect(wrong.isCorrect, isFalse);
      expect(wrong.correctOptionId, 'hi2_b');
    });

    test('a missing answer or an unknown option is refused', () async {
      final r = await repo.submit('history', {'hi1': 'hi1_a'});
      expect((r as Error).failure.code, ErrorCodes.validation);
      final bad = await repo.check(
        'history',
        questionId: 'hi1',
        optionId: 'nope',
      );
      expect((bad as Error).failure.code, ErrorCodes.validation);
      final missing = await repo.getQuiz('nope');
      expect((missing as Error).failure.code, ErrorCodes.quizNotFound);
    });

    test('only a better score adds XP (no duplicate rewards)', () async {
      final right = await _rightAnswers(repo, 'history');
      final twoRight = {...right, 'hi3': 'hi3_a'};

      final first = _ok(await repo.submit('history', twoRight));
      expect((first.correct, first.scoreXp, first.xpAwarded), (2, 40, 40));
      expect(first.isNewBest, isTrue);

      final same = _ok(await repo.submit('history', twoRight));
      expect((same.xpAwarded, same.isNewBest), (0, false));

      final better = _ok(await repo.submit('history', right));
      expect((better.correct, better.xpAwarded), (3, 20));

      final hub = _ok(await repo.getHub());
      expect(hub.summary.completed, 1);
      expect(hub.summary.pointsEarned, 60);
      expect((hub.summary.bestCorrect, hub.summary.bestTotal), (3, 3));
      expect(hub.summary.recent, hasLength(3));
      expect(hub.quizzes.firstWhere((q) => q.id == 'history').bestCorrect, 3);
    });
  });

  test('remote follows the contract: paths, bodies and shapes', () async {
    final api = FakeApi((r) {
      return switch ((r.method, r.path)) {
        ('GET', '/quizzes') => reply(200, {
          'data': [
            {
              'id': 'history',
              'title_en': 'History of Aswan',
              'title_ar': 'تاريخ أسوان',
              'subtitle_en': 'A city',
              'subtitle_ar': 'مدينة',
              'image': 'https://cdn.test/history.jpg',
              'question_count': 3,
              'minutes': 2,
              'difficulty': 'easy',
              'max_xp': 60,
              'is_featured': false,
              'best_correct': 2,
            },
          ],
        }),
        ('GET', '/quizzes/summary') => reply(200, {
          'data': {
            'completed': 1,
            'total': 6,
            'points_earned': 40,
            'best_correct': 2,
            'best_total': 3,
            'recent': <Object>[],
          },
        }),
        ('POST', '/quizzes/history/check') => reply(200, {
          'data': {
            'question_id': 'hi1',
            'is_correct': true,
            'correct_option_id': 'hi1_a',
            'explanation_en': 'On the Nile.',
            'explanation_ar': 'على النيل.',
          },
        }),
        ('POST', '/quizzes/history/attempts') => reply(201, {
          'data': {
            'correct': 3,
            'total': 3,
            'score_xp': 60,
            'xp_awarded': 20,
            'best_correct': 3,
            'is_new_best': true,
          },
        }),
        _ => reply(404, apiError('QUIZ_NOT_FOUND')),
      };
    });
    final repo = QuizRepositoryImpl(QuizRemoteDataSource(api.client()));

    final hub = _ok(await repo.getHub());
    expect(hub.quizzes.single.bestCorrect, 2);
    expect(hub.quizzes.single.difficulty, QuizDifficulty.easy);
    expect(hub.summary.pointsEarned, 40);

    final check = _ok(
      await repo.check('history', questionId: 'hi1', optionId: 'hi1_a'),
    );
    expect(check.isCorrect, isTrue);
    final checkBody = api.requests.last.data as Map;
    expect(checkBody, {'question_id': 'hi1', 'option_id': 'hi1_a'});

    final result = _ok(
      await repo.submit('history', {'hi1': 'hi1_a', 'hi2': 'hi2_b'}),
    );
    expect(result.xpAwarded, 20);
    expect(api.requests.last.data, {
      'answers': [
        {'question_id': 'hi1', 'option_id': 'hi1_a'},
        {'question_id': 'hi2', 'option_id': 'hi2_b'},
      ],
    });

    final missing = await repo.getQuiz('gone');
    expect((missing as Error).failure.code, ErrorCodes.quizNotFound);
  });

  test('view model: Check needs an answer; the choice locks after', () async {
    final container = ProviderContainer(
      overrides: [
        quizDataSourceProvider.overrideWithValue(
          QuizMockDataSource(delay: Duration.zero),
        ),
      ],
    );
    addTearDown(container.dispose);
    final sub = container.listen(quizPlayProvider('history'), (_, _) {});
    await container.read(quizPlayProvider('history').future);
    final vm = container.read(quizPlayProvider('history').notifier);

    expect(await vm.checkAnswer(), kNoAnswerChosen);
    expect(await vm.next(), isNull);
    expect(sub.read().value!.index, 0, reason: 'no Next before Check');

    vm.select('hi1_b');
    expect(await vm.checkAnswer(), isNull);
    vm.select('hi1_a');
    final s = sub.read().value!;
    expect(s.answers['hi1'], 'hi1_b', reason: 'locked after Check');
    expect(s.check!.isCorrect, isFalse);
  });

  testWidgets('"+" > Aswan Quiz: a full round, result, review, retake', (
    tester,
  ) async {
    final (_, router) = await _signedIn(tester);
    await tester.tap(find.bySemanticsLabel('Open discoveries'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aswan Quiz'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/quiz');
    expect(find.byType(QuizHubScreen), findsOneWidget);
    expect(find.text('How well do you know Aswan?'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Completed: 0/6')), findsOneWidget);

    await tester.tap(find.text('History of Aswan'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/quiz/history');
    expect(find.text('Up to 60 XP'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Start quiz'), 200);
    await tester.tap(find.text('Start quiz'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/quiz/history/play');

    // Question 1: Check is off until an answer is chosen.
    expect(find.text('Which river is Aswan on?'), findsOneWidget);
    final check = _inPlay(find.widgetWithText(FilledButton, 'Check answer'));
    expect(tester.widget<FilledButton>(check).onPressed, isNull);
    await tester.tap(find.text('Nile'));
    await tester.pumpAndSettle();
    await tester.tap(check);
    await tester.pumpAndSettle();
    await _scrollTo(tester, find.text("That's right. Nicely done!"));
    expect(find.text("That's right. Nicely done!"), findsOneWidget);
    await _scrollTo(tester, find.text('Next question'));
    await tester.tap(find.text('Next question'));
    await tester.pumpAndSettle();

    // Question 2: a wrong answer shows the right one and an explanation.
    expect(find.text('2 / 3'), findsOneWidget);
    await tester.tap(find.text('Sinai'));
    await tester.pumpAndSettle();
    await _scrollTo(tester, find.text('Check answer'));
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();
    await _scrollTo(tester, find.text('A chance to learn something new'));
    expect(
      find.bySemanticsLabel(RegExp('South, Correct answer')),
      findsOneWidget,
    );
    await _scrollTo(tester, find.text('Next question'));
    await tester.tap(find.text('Next question'));
    await tester.pumpAndSettle();

    // Question 3, then the result.
    await tester.tap(find.text('Granite'));
    await tester.pumpAndSettle();
    await _scrollTo(tester, find.text('Check answer'));
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();
    await _scrollTo(tester, find.text('See results'));
    await tester.tap(find.text('See results'));
    await tester.pumpAndSettle();

    expect(find.text('Every question opens a story.'), findsOneWidget);
    expect(find.text('2/3'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Score XP: 40')), findsOneWidget);
    await _scrollTo(tester, find.text('+40 XP added to your total'));

    await _scrollTo(tester, find.text('Review answers'));
    await tester.tap(find.text('Review answers'));
    await tester.pumpAndSettle();
    expect(find.text('Answers, and the stories behind them'), findsOneWidget);
    expect(find.text('Your answer: Sinai'), findsOneWidget);
    expect(find.text('Correct: South'), findsOneWidget);
    await _scrollTo(tester, find.text('Back to results'));
    await tester.tap(find.text('Back to results'));
    await tester.pumpAndSettle();

    await _scrollTo(tester, find.text('Try again'));
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 3'), findsOneWidget);
  });

  testWidgets('leaving in the middle asks first', (tester) async {
    final (_, router) = await _signedIn(tester);
    unawaited(router.push('/quiz/history/play'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Leave this quiz?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/quiz/history/play');

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Leave'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/home');
  });

  testWidgets('Arabic: right to left, Arabic letters', (tester) async {
    final (container, router) = await _signedIn(tester);
    container.read(localeProvider.notifier).setLocale(LocaleController.arabic);
    unawaited(router.push('/quiz/history/play'));
    await tester.pumpAndSettle();
    expect(find.text('على أي نهر تقع أسوان؟'), findsOneWidget);
    expect(find.text('أ'), findsOneWidget);
    expect(find.text('النيل'), findsOneWidget);
  });
}
