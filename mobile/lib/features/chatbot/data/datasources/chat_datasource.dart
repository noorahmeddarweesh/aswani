import '../models/chat_dto.dart';

abstract interface class ChatDataSource {
  Future<ConversationDto> getConversation(String id);

  Future<ConversationDto> getLatestConversation();

  Future<ChatSendResultDto> sendMessage({
    String? requestId,
    String? conversationId,
    required String message,
    String? intent,
    String? itineraryId,
  });
}
