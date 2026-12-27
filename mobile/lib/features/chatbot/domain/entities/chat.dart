enum ChatMessageRole {
  user,
  assistant;

  static ChatMessageRole fromWire(String value) => values.firstWhere(
    (role) => role.name == value,
    orElse: () => ChatMessageRole.assistant,
  );
}

class MessageAttachment {
  const MessageAttachment({required this.type, required this.itineraryId});

  final String type;
  final String itineraryId;
}

class SuggestedReply {
  const SuggestedReply({required this.id, required this.label});

  final String id;
  final String label;
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.createdAt,
    this.attachments = const [],
    this.suggestedReplies = const [],
  });

  final String id;
  final ChatMessageRole role;
  final String text;
  final String createdAt;
  final List<MessageAttachment> attachments;
  final List<SuggestedReply> suggestedReplies;
}

class Conversation {
  const Conversation({
    required this.id,
    required this.updatedAt,
    required this.messages,
  });

  final String id;
  final String updatedAt;
  final List<ChatMessage> messages;
}

class ChatSendResult {
  const ChatSendResult({
    required this.conversationId,
    required this.userMessage,
    required this.assistantMessage,
  });

  final String conversationId;
  final ChatMessage userMessage;
  final ChatMessage assistantMessage;
}
