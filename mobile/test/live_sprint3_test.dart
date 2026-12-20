import 'dart:io';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aswani/core/config/env.dart';
import 'package:aswani/core/storage/app_bootstrap.dart';
import 'package:aswani/core/storage/key_value_store.dart';
import 'package:aswani/core/network/upload.dart';
import 'package:aswani/features/quiz/quiz_providers.dart';
import 'package:aswani/features/quiz/data/models/quiz_dtos.dart';
import 'package:aswani/features/challenges/challenges_providers.dart';
import 'package:aswani/features/challenges/data/models/challenge_dto.dart';
import 'package:aswani/features/passport/passport_providers.dart';
import 'package:aswani/features/passport/data/models/passport_dtos.dart';
import 'package:aswani/features/hidden_gems/hidden_gems_providers.dart';
import 'package:aswani/features/hidden_gems/data/models/hidden_gem_dtos.dart';
import 'package:aswani/features/travel_diary/travel_diary_providers.dart';
import 'package:aswani/features/travel_diary/data/models/memory_dto.dart';
import 'package:aswani/features/notifications/notifications_providers.dart';
import 'package:aswani/features/notifications/data/models/notification_dto.dart';
import 'package:aswani/features/local_hero/local_hero_providers.dart';
import 'package:aswani/features/leaderboard/leaderboard_providers.dart';
import 'package:aswani/features/leaderboard/data/models/leaderboard_dtos.dart';

/// Run only against a locally seeded API with a fresh disposable account.
/// This earns rewards and clears the account's notification inbox.
void main() {
  final path = Platform.environment['ASWANI_SPRINT3_TOKEN_FILE'];
  if (path == null || Env.useMocks) return;
  test('all Sprint 3 remote sources and response mappings', () async {
    expect(Uri.parse(Env.baseUrl).host, anyOf('localhost', '127.0.0.1'));
    final scope = ProviderContainer();
    addTearDown(scope.dispose);
    await scope
        .read(secureStoreProvider)
        .write(
          StorageKeys.accessToken,
          (await File(path).readAsString()).trim(),
        );
    final quiz = scope.read(quizDataSourceProvider);
    expect((await quiz.getQuizzes()).map(QuizDtos.quiz), isNotEmpty);
    final details = await quiz.getQuiz('history');
    QuizDtos.details(details);
    final answers = <Map<String, String>>[];
    for (final question in details['questions'] as List) {
      final id = question['id'] as String;
      final check = QuizDtos.check(
        await quiz.check(
          'history',
          questionId: id,
          optionId: question['options'][0]['id'] as String,
        ),
      );
      answers.add({'question_id': id, 'option_id': check.correctOptionId});
    }
    expect(
      QuizDtos.result(await quiz.submit('history', answers)).xpAwarded,
      60,
    );
    QuizDtos.summary(await quiz.getSummary());

    final challenges = scope.read(challengesDataSourceProvider);
    expect(await challenges.getChallenges(), isNotEmpty);
    ChallengeDto(await challenges.getChallenge('d_review')).toEntity();
    await challenges.start('d_review');
    await challenges.logProgress(
      'd_review',
      text: 'Nice river view from the terrace at sunset.',
    );
    expect((await challenges.claim('d_review'))['xp_awarded'], 60);

    final passport = scope.read(passportDataSourceProvider);
    expect(await passport.getStamps('temples'), isNotEmpty);
    final stamp = await passport.getStamp('philae');
    Map<String, dynamic> gps(Map<String, dynamic> m) => {
      'method': 'gps',
      'latitude': m['latitude'],
      'longitude': m['longitude'],
      'accuracy_m': 5,
    };
    PassportDtos.checkIn(await passport.checkIn('philae', gps(stamp)));
    expect(await passport.getAchievements(), isNotEmpty);
    PassportDtos.summary(await passport.getSummary());

    final gems = scope.read(hiddenGemsDataSourceProvider);
    HiddenGemDtos.hub(await gems.getGems(), await gems.getSummary());
    const id = 'quiet_island';
    final secret = await gems.getGem(id);
    expect(secret['destination'], isNull);
    for (var i = 0; i < (secret['clue_count'] as int); i++) {
      HiddenGemDtos.gem(await gems.revealClue(id));
    }
    final revealed = await gems.revealDestination(id);
    expect(
      (await gems.checkIn(
        id,
        gps(revealed['destination'] as Map<String, dynamic>),
      ))['xp_awarded'],
      90,
    );

    final diary = scope.read(travelDiaryDataSourceProvider);
    final fields = {
      'title': 'Island day',
      'place_name': 'Aswan',
      'visited_on': '2025-05-12',
      'tags': ['nile', 'culture'],
    };
    final file = UploadFile(
      name: 'day.png',
      path: 'day.png',
      bytes: base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=',
      ),
    );
    final created = await diary.create(fields, [file]);
    final key = created['id'] as String;
    MemoryDto.memory(await diary.getMemory(key));
    expect((await diary.getMemories()).items, isNotEmpty);
    MemoryDto.summary(await diary.getSummary());
    final edited = await diary.update(key, {
      ...fields,
      'keep_photos': created['photos'],
    }, []);
    expect(edited['photos'], hasLength(1));
    await diary.delete(key);

    final board = scope.read(leaderboardDataSourceProvider);
    LeaderboardDtos.board(await board.getBoard('explorers', 'weekly'));
    LeaderboardDtos.detail(await board.getEntry('explorers', 'me', 'weekly'));
    expect(
      (await scope
          .read(localHeroDataSourceProvider)
          .getJourney())['milestones'],
      isNotEmpty,
    );
    final inbox = scope.read(notificationsDataSourceProvider);
    expect(await inbox.getUnreadCount(), greaterThan(0));
    final first = (await inbox.getNotifications()).items.first;
    NotificationDto(first).toEntity();
    await inbox.markRead(first['id'] as String);
    await inbox.markAllRead();
    await inbox.clearAll();
    expect((await inbox.getNotifications()).items, isEmpty);
  });
}
