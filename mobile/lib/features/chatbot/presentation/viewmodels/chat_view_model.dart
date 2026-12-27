import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/result/result.dart';
import '../../chatbot_providers.dart';
import '../../domain/entities/chat.dart';

class ChatState {
  const ChatState({
    this.messages = const [],
    this.conversationId,
    this.isLoading = false,
    this.errorCode,
    this.failedMessage,
    this.failedIntent,
    this.failedItineraryId,
  });

  final List<ChatMessage> messages;
  final String? conversationId;
  final bool isLoading;
  final String? errorCode;
  final String? failedMessage;
  final String? failedIntent;
  final String? failedItineraryId;

  ChatState copyWith({
    List<ChatMessage>? messages,
    String? conversationId,
    bool? isLoading,
    String? errorCode,
    bool clearError = false,
    String? failedMessage,
    String? failedIntent,
    String? failedItineraryId,
  }) => ChatState(
    messages: messages ?? this.messages,
    conversationId: conversationId ?? this.conversationId,
    isLoading: isLoading ?? this.isLoading,
    errorCode: clearError ? null : (errorCode ?? this.errorCode),
    failedMessage: failedMessage ?? this.failedMessage,
    failedIntent: failedIntent ?? this.failedIntent,
    failedItineraryId: failedItineraryId ?? this.failedItineraryId,
  );

  ChatMessage? get latestAssistant => messages
      .where((message) => message.role == ChatMessageRole.assistant)
      .lastOrNull;

  String? get lastItineraryId {
    for (final message in messages.reversed) {
      for (final attachment in message.attachments.reversed) {
        if (attachment.type == 'itinerary') return attachment.itineraryId;
      }
    }
    return null;
  }
}

class ChatViewModel extends AsyncNotifier<ChatState> {
  ChatViewModel({this.conversationId, this.initialMessage, this.intent});

  final String? conversationId;
  final String? initialMessage;
  final String? intent;

  @override
  Future<ChatState> build() async {
    ChatState state = const ChatState();
    if (conversationId != null) {
      final result = await ref
          .read(chatRepositoryProvider)
          .getConversation(conversationId!);
      state = switch (result) {
        Success(:final value) => ChatState(
          messages: value.messages,
          conversationId: value.id,
        ),
        Error(:final failure) => throw failure,
      };
    }
    if (initialMessage != null) {
      return _send(state, initialMessage!, intent: intent);
    }
    return state;
  }

  Future<ChatState> _send(
    ChatState current,
    String message, {
    String? intent,
    String? itineraryId,
  }) async {
    final result = await ref
        .read(chatRepositoryProvider)
        .sendMessage(
          conversationId: current.conversationId,
          message: message,
          intent: intent,
          itineraryId: itineraryId,
        );
    return switch (result) {
      Success(:final value) => ChatState(
        messages: [
          ...current.messages,
          value.userMessage,
          value.assistantMessage,
        ],
        conversationId: value.conversationId,
      ),
      Error(:final failure) => current.copyWith(
        errorCode: failure.code,
        failedMessage: message,
        failedIntent: intent,
        failedItineraryId: itineraryId,
      ),
    };
  }

  Future<String?> sendMessage(
    String message, {
    String? intent,
    String? itineraryId,
  }) async {
    final current = state.value;
    if (current == null || current.isLoading) return null;
    state = AsyncValue.data(
      current.copyWith(isLoading: true, clearError: true),
    );
    final next = await _send(
      current,
      message,
      intent: intent,
      itineraryId: itineraryId,
    );
    if (!ref.mounted) return null;
    state = AsyncValue.data(next.copyWith(isLoading: false));
    return next.errorCode;
  }

  Future<void> retry() async {
    final current = state.value;
    if (current == null) return;
    final message = current.failedMessage;
    if (message == null) return;
    await sendMessage(
      message,
      intent: current.failedIntent,
      itineraryId: current.failedItineraryId,
    );
  }
}
