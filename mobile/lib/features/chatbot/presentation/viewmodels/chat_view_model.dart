import 'dart:async';

import 'package:uuid/uuid.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/result/result.dart';
import '../../chatbot_providers.dart';
import '../../domain/entities/chat.dart';

class ChatState {
  const ChatState({
    this.messages = const [],
    this.conversationId,
    this.isLoading = false,
    this.outgoing,
    this.errorCode,
    this.failedMessage,
    this.failedIntent,
    this.failedItineraryId,
  });

  final List<ChatMessage> messages;
  final String? conversationId;
  final bool isLoading;
  final ChatMessage? outgoing;
  final String? errorCode;
  final String? failedMessage;
  final String? failedIntent;
  final String? failedItineraryId;

  ChatState copyWith({
    List<ChatMessage>? messages,
    String? conversationId,
    bool? isLoading,
    ChatMessage? outgoing,
    String? errorCode,
    bool clearError = false,
    String? failedMessage,
    String? failedIntent,
    String? failedItineraryId,
  }) => ChatState(
    messages: messages ?? this.messages,
    conversationId: conversationId ?? this.conversationId,
    isLoading: isLoading ?? this.isLoading,
    outgoing: outgoing ?? this.outgoing,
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
    final prompt = initialMessage?.trim();
    if (prompt != null && prompt.isNotEmpty) {
      // Publish the conversation before starting the first network request.
      unawaited(
        Future<void>(() async {
          if (ref.mounted) await sendMessage(prompt, intent: intent);
        }),
      );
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
          requestId: current.outgoing?.id,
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

  bool get canSend => state.value?.isLoading == false;

  Future<String?> sendMessage(
    String message, {
    String? requestId,
    String? intent,
    String? itineraryId,
  }) async {
    final current = state.value;
    if (current == null || current.isLoading || message.trim().isEmpty) {
      return null;
    }
    // Keep the local bubble separate from persisted history. A retry replaces it.
    final pending = current.copyWith(
      isLoading: true,
      clearError: true,
      outgoing: ChatMessage(
        id: requestId ?? const Uuid().v4(),
        role: ChatMessageRole.user,
        text: message,
        createdAt: DateTime.now().toUtc().toIso8601String(),
      ),
    );
    state = AsyncValue.data(pending);
    final next = await _send(
      pending,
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
      requestId: current.outgoing?.id,
      intent: current.failedIntent,
      itineraryId: current.failedItineraryId,
    );
  }
}
