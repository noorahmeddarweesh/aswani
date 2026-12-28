import '../../../../core/errors/app_exception.dart';
import '../../../../core/errors/failure.dart';
import '../models/chat_dto.dart';
import 'chat_datasource.dart';

class ChatMockDataSource implements ChatDataSource {
  ChatMockDataSource({this.delay = const Duration(milliseconds: 500)});

  final Duration delay;

  static const String _conversationId = 'conv_mock';
  final List<ChatMessageDto> _messages = [];

  Future<void> _wait() async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
  }

  @override
  Future<ConversationDto> getConversation(String id) async {
    await _wait();
    if (id != _conversationId) {
      throw const AppException(
        code: ErrorCodes.conversationNotFound,
        statusCode: 404,
        message: 'Conversation not found',
      );
    }

    return ConversationDto(
      id: id,
      updatedAt: '2026-12-19T00:00:00Z',
      messages: List<ChatMessageDto>.of(_messages),
    );
  }

  @override
  Future<ConversationDto> getLatestConversation() async {
    await _wait();
    final messages = _messages.isEmpty
        ? [
            const ChatMessageDto(
              id: 'assistant-welcome',
              role: 'assistant',
              text: 'Welcome to Smart Syenu.',
              createdAt: '2026-12-19T00:00:00Z',
              attachments: [],
              suggestedReplies: [],
            ),
          ]
        : List<ChatMessageDto>.of(_messages);
    return ConversationDto(
      id: _conversationId,
      updatedAt: '2026-12-19T00:00:00Z',
      messages: messages,
    );
  }

  @override
  Future<ChatSendResultDto> sendMessage({
    String? requestId,
    String? conversationId,
    required String message,
    String? intent,
    String? itineraryId,
  }) async {
    await _wait();
    if (message.trim().isEmpty || message.length > 500) {
      throw const AppException(
        code: ErrorCodes.validation,
        statusCode: 422,
        message: 'Message must contain 1 to 500 characters',
      );
    }

    const now = '2026-12-19T00:00:00Z';
    final user = ChatMessageDto(
      id: 'user-${_messages.length + 1}',
      role: 'user',
      text: message,
      createdAt: now,
      attachments: const [],
      suggestedReplies: const [],
    );
    final isPlan = intent == 'plan_day';
    final assistant = ChatMessageDto(
      id: 'assistant-${_messages.length + 2}',
      role: 'assistant',
      text: isPlan
          ? 'I prepared a plan for your trip'
          : 'I can help you refine this trip.',
      createdAt: now,
      attachments: isPlan
          ? const [
              MessageAttachmentDto(type: 'itinerary', itineraryId: 'it_01'),
            ]
          : const [],
      suggestedReplies: isPlan
          ? const [
              SuggestedReplyDto(id: 'see-more', label: 'What else can I see?'),
              SuggestedReplyDto(
                id: 'duration',
                label: 'How long should I spend?',
              ),
              SuggestedReplyDto(id: 'another-plan', label: 'Find another plan'),
            ]
          : const [],
    );
    _messages.addAll([user, assistant]);

    return ChatSendResultDto(
      conversationId: conversationId ?? _conversationId,
      userMessage: user,
      assistantMessage: assistant,
    );
  }
}
