class MessageAttachmentDto {
  const MessageAttachmentDto({required this.type, required this.itineraryId});

  factory MessageAttachmentDto.fromJson(Map<String, dynamic> json) =>
      MessageAttachmentDto(
        type: json['type'] as String,
        itineraryId: json['itinerary_id'] as String,
      );

  final String type;
  final String itineraryId;
}

class SuggestedReplyDto {
  const SuggestedReplyDto({required this.id, required this.label});

  factory SuggestedReplyDto.fromJson(Map<String, dynamic> json) =>
      SuggestedReplyDto(
        id: json['id'] as String,
        label: json['label'] as String,
      );

  final String id;
  final String label;
}

class ChatMessageDto {
  const ChatMessageDto({
    required this.id,
    required this.role,
    required this.text,
    required this.createdAt,
    required this.attachments,
    required this.suggestedReplies,
  });

  factory ChatMessageDto.fromJson(Map<String, dynamic> json) => ChatMessageDto(
    id: json['id'] as String,
    role: json['role'] as String,
    text: json['text'] as String,
    createdAt: json['created_at'] as String,
    attachments: [
      for (final attachment
          in json['attachments'] as List<dynamic>? ?? const [])
        MessageAttachmentDto.fromJson(attachment as Map<String, dynamic>),
    ],
    suggestedReplies: [
      for (final reply
          in json['suggested_replies'] as List<dynamic>? ?? const [])
        SuggestedReplyDto.fromJson(reply as Map<String, dynamic>),
    ],
  );

  final String id;
  final String role;
  final String text;
  final String createdAt;
  final List<MessageAttachmentDto> attachments;
  final List<SuggestedReplyDto> suggestedReplies;
}

class ConversationDto {
  const ConversationDto({
    required this.id,
    required this.updatedAt,
    required this.messages,
  });

  factory ConversationDto.fromJson(Map<String, dynamic> json) =>
      ConversationDto(
        id: json['id'] as String,
        updatedAt: json['updated_at'] as String,
        messages: [
          for (final message in json['messages'] as List<dynamic>)
            ChatMessageDto.fromJson(message as Map<String, dynamic>),
        ],
      );

  final String id;
  final String updatedAt;
  final List<ChatMessageDto> messages;
}

class ChatSendResultDto {
  const ChatSendResultDto({
    required this.conversationId,
    required this.userMessage,
    required this.assistantMessage,
  });

  factory ChatSendResultDto.fromJson(Map<String, dynamic> json) =>
      ChatSendResultDto(
        conversationId: json['conversation_id'] as String,
        userMessage: ChatMessageDto.fromJson(
          json['user_message'] as Map<String, dynamic>,
        ),
        assistantMessage: ChatMessageDto.fromJson(
          json['assistant_message'] as Map<String, dynamic>,
        ),
      );

  final String conversationId;
  final ChatMessageDto userMessage;
  final ChatMessageDto assistantMessage;
}
