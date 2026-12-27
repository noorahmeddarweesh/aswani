import '../../../../core/result/result.dart';
import '../entities/chat.dart';

abstract interface class ChatRepository {
  Future<Result<Conversation>> getConversation(String id);

  Future<Result<Conversation>> getLatestConversation();

  Future<Result<ChatSendResult>> sendMessage({
    String? conversationId,
    required String message,
    String? intent,
    String? itineraryId,
  });
}
