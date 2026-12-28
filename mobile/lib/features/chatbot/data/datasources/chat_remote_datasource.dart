import 'dart:io' show HttpException, SocketException;

import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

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
    String? requestId,
    String? conversationId,
    required String message,
    String? intent,
    String? itineraryId,
  }) => apiCall(() async {
    final id = requestId ?? const Uuid().v4();
    Future<Response<Map<String, dynamic>>> post() =>
        _client.post<Map<String, dynamic>>(
          '/ai/chat',
          data: {
            'request_id': id,
            'conversation_id': conversationId,
            'message': message,
            'intent': ?intent,
            if (itineraryId != null) 'context': {'itinerary_id': itineraryId},
          },
          options: Options(receiveTimeout: aiReceiveTimeout),
        );
    Response<Map<String, dynamic>> response;
    try {
      response = await post();
    } on DioException catch (e) {
      final temporary =
          (e.type == DioExceptionType.unknown &&
              (e.error is HttpException || e.error is SocketException)) ||
          const {
            DioExceptionType.connectionError,
            DioExceptionType.connectionTimeout,
            DioExceptionType.sendTimeout,
            DioExceptionType.receiveTimeout,
          }.contains(e.type) ||
          const {502, 503, 504}.contains(e.response?.statusCode);
      if (!temporary) rethrow;
      await Future<void>.delayed(const Duration(milliseconds: 450));
      response = await post();
    }
    return ChatSendResultDto.fromJson(
      response.data!['data'] as Map<String, dynamic>,
    );
  });
}
