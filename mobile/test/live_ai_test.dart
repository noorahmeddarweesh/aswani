import 'dart:io';

import 'package:aswani/core/config/env.dart';
import 'package:aswani/core/network/api_client.dart';
import 'package:aswani/core/storage/app_bootstrap.dart';
import 'package:aswani/core/storage/key_value_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Opt in with USE_MOCKS=false, BASE_URL and ASWANI_TEST_TOKEN_FILE.
/// Use a disposable account. These requests create chat and itinerary records.
void main() {
  final path = Platform.environment['ASWANI_TEST_TOKEN_FILE'];
  if (path == null || Env.useMocks) return;

  final container = ProviderContainer();
  setUpAll(() async {
    final token = (await File(path).readAsString()).trim();
    await container
        .read(secureStoreProvider)
        .write(StorageKeys.accessToken, token);
  });
  tearDownAll(container.dispose);

  final client = container.read(apiClientProvider);
  final timeout = Options(receiveTimeout: aiReceiveTimeout);

  Future<Map<String, dynamic>> getData(String path) async {
    final response = await client.get<Map<String, dynamic>>(
      '/ai/$path',
      options: timeout,
    );
    return response.data!['data'] as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> send(String message, {String? intent}) async {
    final response = await client.post<Map<String, dynamic>>(
      '/ai/chat',
      data: {'message': message, 'intent': ?intent},
      options: timeout,
    );
    return response.data!['data'] as Map<String, dynamic>;
  }

  test('live chat and history', () async {
    final result = await send('Briefly welcome me to Aswan. Mention the Nile.');
    final text = result['assistant_message']['text'] as String;
    expect(text, isNotEmpty);
    final id = result['conversation_id'] as String;
    final history = await getData('conversations/$id');
    expect((history['messages'] as List).last['text'], text);
    expect((await getData('conversations/latest'))['id'], id);
  });

  test('history page with reasons', () async {
    final response = await client.get<Map<String, dynamic>>(
      '/ai/recommendations',
      queryParameters: {'interest': 'history', 'limit': 3},
      options: timeout,
    );
    final page = response.data!;
    expect(page['data'], hasLength(3));
    expect(page['meta']['total'], greaterThanOrEqualTo(3));
    for (final item in page['data'] as List) {
      expect(item['reason'] as String, isNotEmpty);
    }
  });

  test('plan a day with mapped stops and save it', () async {
    final result = await send('Plan one day in Aswan.', intent: 'plan_day');
    final attachments = result['assistant_message']['attachments'] as List;
    final id = attachments.first['itinerary_id'] as String;
    final trip = await getData('itineraries/$id');
    final stops = (trip['days'] as List).single['stops'] as List;
    expect(stops.length, greaterThanOrEqualTo(3));
    for (final stop in stops) {
      expect(stop['place_id'] as String, isNotEmpty);
      expect(stop['latitude'], inInclusiveRange(-90, 90));
      expect(stop['longitude'], inInclusiveRange(-180, 180));
    }
    final savePath = '/ai/itineraries/$id/save';
    await client.post<void>(savePath);
    try {
      expect((await getData('itineraries/$id'))['is_saved'], isTrue);
    } finally {
      await client.delete<void>(savePath);
    }
    expect((await getData('itineraries/$id'))['is_saved'], isFalse);
  });
}
