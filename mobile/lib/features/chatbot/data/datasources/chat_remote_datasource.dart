import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../models/chat_dto.dart';
import 'chat_datasource.dart';

class ChatRemoteDataSource implements ChatDataSource {
  ChatRemoteDataSource(this._client);

  final Dio _client;

  @override
  Future<ConversationDto> getConversation(String id) => apiCall(() async {
    final response = await _client.get<Map<String, dynamic>>(
      '/ai/conversations/${Uri.encodeComponent(id)}',
      options: Options(receiveTimeout: aiReceiveTimeout),
    );
    return ConversationDto.fromJson(
      response.data!['data'] as Map<String, dynamic>,
    );
  });

  @override
  Future<ConversationDto> getLatestConversation() => apiCall(() async {
    final response = await _client.get<Map<String, dynamic>>(
      '/ai/conversations/latest',
      options: Options(receiveTimeout: aiReceiveTimeout),
    );
    return ConversationDto.fromJson(
      response.data!['data'] as Map<String, dynamic>,
    );
  });

  @override
  Future<ChatSendResultDto> sendMessage({
    String? conversationId,
    required String message,
    String? intent,
    String? itineraryId,
  }) => apiCall(() async {
    final response = await _client.post<Map<String, dynamic>>(
      '/ai/chat',
      data: {
        'conversation_id': conversationId,
        'message': message,
        'intent': ?intent,
        if (itineraryId != null) 'context': {'itinerary_id': itineraryId},
      },
      options: Options(receiveTimeout: aiReceiveTimeout),
    );
    return ChatSendResultDto.fromJson(
      response.data!['data'] as Map<String, dynamic>,
    );
  });
}
