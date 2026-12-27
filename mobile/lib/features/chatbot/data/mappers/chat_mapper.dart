import '../../domain/entities/chat.dart';
import '../models/chat_dto.dart';

extension ChatMapper on ChatMessageDto {
  ChatMessage toEntity() => ChatMessage(
    id: id,
    role: ChatMessageRole.fromWire(role),
    text: text,
    createdAt: createdAt,
    attachments: attachments
        .map(
          (attachment) => MessageAttachment(
            type: attachment.type,
            itineraryId: attachment.itineraryId,
          ),
        )
        .toList(),
    suggestedReplies: suggestedReplies
        .map((reply) => SuggestedReply(id: reply.id, label: reply.label))
        .toList(),
  );
}

extension ConversationMapper on ConversationDto {
  Conversation toEntity() => Conversation(
    id: id,
    updatedAt: updatedAt,
    messages: messages.map((message) => message.toEntity()).toList(),
  );
}

extension ChatSendResultMapper on ChatSendResultDto {
  ChatSendResult toEntity() => ChatSendResult(
    conversationId: conversationId,
    userMessage: userMessage.toEntity(),
    assistantMessage: assistantMessage.toEntity(),
  );
}
