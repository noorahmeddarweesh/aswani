import 'dart:io';

import 'package:aswani/core/config/env.dart';
import 'package:aswani/core/storage/app_bootstrap.dart';
import 'package:aswani/core/storage/key_value_store.dart';
import 'package:aswani/features/chatbot/chatbot_providers.dart';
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

  final chat = container.read(chatDataSourceProvider);
  final trips = container.read(itinerariesDataSourceProvider);
  final suggestions = container.read(recommendationsDataSourceProvider);

  test('live chat and history', () async {
    final result = await chat.sendMessage(
      message: 'Briefly welcome me to Aswan. Mention the Nile.',
    );
    final text = result.assistantMessage.text;
    expect(text, isNotEmpty);
    final id = result.conversationId;
    final history = await chat.getConversation(id);
    expect(history.messages.last.text, text);
    expect((await chat.getLatestConversation()).id, id);
  });

  test('history page with reasons', () async {
    final page = await suggestions.getRecommendations(
      interest: 'history',
      limit: 3,
    );
    expect(page.data, hasLength(3));
    expect(page.meta.total, greaterThanOrEqualTo(3));
    for (final item in page.data) {
      expect(item.reason, isNotEmpty);
    }
  });

  test('plan a day with mapped stops and save it', () async {
    final result = await chat.sendMessage(
      message: 'Plan one day in Aswan.',
      intent: 'plan_day',
    );
    final id = result.assistantMessage.attachments.first.itineraryId;
    final trip = await trips.getItinerary(id);
    final stops = trip.days.single.stops;
    expect(stops.length, greaterThanOrEqualTo(3));
    for (final stop in stops) {
      expect(stop.placeId, isNotEmpty);
      expect(stop.latitude, inInclusiveRange(-90, 90));
      expect(stop.longitude, inInclusiveRange(-180, 180));
    }
    await trips.setSaved(id, saved: true);
    try {
      expect((await trips.getItinerary(id)).isSaved, isTrue);
    } finally {
      await trips.setSaved(id, saved: false);
    }
    expect((await trips.getItinerary(id)).isSaved, isFalse);
  });
}
