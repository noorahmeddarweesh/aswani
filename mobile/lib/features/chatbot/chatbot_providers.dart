import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/env.dart';
import '../../core/errors/failure.dart';
import '../../core/network/api_client.dart';
import '../../core/result/result.dart';
import 'data/datasources/recommendations_datasource.dart';
import 'data/datasources/recommendations_mock_datasource.dart';
import 'data/datasources/recommendations_remote_datasource.dart';
import 'data/datasources/chat_datasource.dart';
import 'data/datasources/chat_mock_datasource.dart';
import 'data/datasources/chat_remote_datasource.dart';
import 'data/datasources/itineraries_datasource.dart';
import 'data/datasources/itineraries_mock_datasource.dart';
import 'data/datasources/itineraries_remote_datasource.dart';
import 'data/repositories/itineraries_repository_impl.dart';
import 'data/repositories/chat_repository_impl.dart';
import 'data/repositories/recommendations_repository_impl.dart';
import 'domain/entities/itinerary.dart';
import 'domain/entities/chat.dart';
import 'domain/repositories/chat_repository.dart';
import 'domain/repositories/itineraries_repository.dart';
import 'domain/repositories/recommendations_repository.dart';
import 'presentation/viewmodels/itinerary_view_model.dart';
import 'presentation/viewmodels/chat_view_model.dart';
import 'presentation/viewmodels/suggestions_view_model.dart';

final recommendationsDataSourceProvider = Provider<RecommendationsDataSource>(
  (ref) => Env.useMocks
      ? RecommendationsMockDataSource()
      : RecommendationsRemoteDataSource(ref.watch(apiClientProvider)),
);

final recommendationsRepositoryProvider = Provider<RecommendationsRepository>(
  (ref) => RecommendationsRepositoryImpl(
    ref.watch(recommendationsDataSourceProvider),
  ),
);

final suggestionsProvider =
    Provider.family<
      AsyncNotifierProvider<SuggestionsViewModel, SuggestionsState>,
      String
    >(
      (ref, interest) =>
          AsyncNotifierProvider.autoDispose<
            SuggestionsViewModel,
            SuggestionsState
          >(() => SuggestionsViewModel(interest)),
    );

final itinerariesDataSourceProvider = Provider<ItinerariesDataSource>(
  (ref) => Env.useMocks
      ? ItinerariesMockDataSource()
      : ItinerariesRemoteDataSource(ref.watch(apiClientProvider)),
);

final itinerariesRepositoryProvider = Provider<ItinerariesRepository>(
  (ref) => ItinerariesRepositoryImpl(ref.watch(itinerariesDataSourceProvider)),
);

final itineraryProvider =
    Provider.family<
      AsyncNotifierProvider<ItineraryViewModel, Itinerary>,
      String
    >(
      (ref, id) =>
          AsyncNotifierProvider.autoDispose<ItineraryViewModel, Itinerary>(
            () => ItineraryViewModel(id),
          ),
    );

final chatDataSourceProvider = Provider<ChatDataSource>(
  (ref) => Env.useMocks
      ? ChatMockDataSource()
      : ChatRemoteDataSource(ref.watch(apiClientProvider)),
);

final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => ChatRepositoryImpl(ref.watch(chatDataSourceProvider)),
);

final latestConversationProvider = FutureProvider<Conversation?>((ref) async {
  final result = await ref.read(chatRepositoryProvider).getLatestConversation();
  return switch (result) {
    Success(:final value) => value,
    Error(:final failure) =>
      failure.code == ErrorCodes.conversationNotFound ? null : throw failure,
  };
});

class ChatRequestParams {
  const ChatRequestParams({
    this.conversationId,
    this.initialMessage,
    this.intent,
  });

  final String? conversationId;
  final String? initialMessage;
  final String? intent;

  @override
  bool operator ==(Object other) =>
      other is ChatRequestParams &&
      conversationId == other.conversationId &&
      initialMessage == other.initialMessage &&
      intent == other.intent;

  @override
  int get hashCode => Object.hash(conversationId, initialMessage, intent);
}

final chatProvider =
    Provider.family<
      AsyncNotifierProvider<ChatViewModel, ChatState>,
      ChatRequestParams
    >(
      (ref, params) =>
          AsyncNotifierProvider.autoDispose<ChatViewModel, ChatState>(
            () => ChatViewModel(
              conversationId: params.conversationId,
              initialMessage: params.initialMessage,
              intent: params.intent,
            ),
          ),
    );
