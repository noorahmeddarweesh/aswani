import 'package:aswani/core/errors/app_exception.dart';
import 'package:aswani/features/chatbot/data/datasources/chat_remote_datasource.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_api.dart';

void main() {
  test('a dropped response retries once with the same request ID', () async {
    var calls = 0;
    final api = FakeApi((request) {
      if (++calls == 1) {
        throw DioException.connectionError(
          requestOptions: request,
          reason: 'lost',
        );
      }
      Map<String, String> message(String role, String text) => {
        'id': role,
        'role': role,
        'text': text,
        'created_at': '2026-12-01T00:00:00Z',
      };
      return reply(200, {
        'data': {
          'conversation_id': 'thread',
          'user_message': message('user', 'مرحبا'),
          'assistant_message': message('assistant', 'أهلاً'),
        },
      });
    });
    final response = await ChatRemoteDataSource(api.client())
        .sendMessage(message: 'مرحبا');
    expect(response.assistantMessage.text, 'أهلاً');
    expect(api.requests, hasLength(2));
    expect(api.requests.first.data, api.requests.last.data);
    expect((api.requests.first.data as Map)['request_id'], isNotEmpty);
  });

  test(
    'short outages use fresh transports and preserve one message ID',
    () async {
      final attempts = <FakeApi>[];
      final remote = ChatRemoteDataSource(
        FakeApi((_) => reply(400)).client(),
        transport: () {
          final api = FakeApi(
            (request) => throw DioException.connectionError(
              requestOptions: request,
              reason: 'lost',
            ),
          );
          attempts.add(api);
          return api;
        },
      );
      await expectLater(
        remote.sendMessage(message: 'hello'),
        throwsA(isA<AppException>()),
      );
      expect(attempts, hasLength(3));
      expect(
        attempts
            .map((a) => (a.requests.single.data as Map)['request_id'])
            .toSet(),
        hasLength(1),
      );
    },
  );

  test('a rejected request is not retried', () async {
    final api = FakeApi((_) => reply(429, apiError('TOO_MANY_REQUESTS')));
    await expectLater(
      ChatRemoteDataSource(api.client()).sendMessage(message: 'hello'),
      throwsA(isA<AppException>()),
    );
    expect(api.requests, hasLength(1));
  });
}
