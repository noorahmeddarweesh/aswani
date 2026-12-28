import 'dart:io' show HttpException, SocketException;

import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/network/api_client.dart';
import '../models/chat_dto.dart';
import 'chat_datasource.dart';

class ChatRemoteDataSource implements ChatDataSource {
  ChatRemoteDataSource(this._client, {this.transport});

  final HttpClientAdapter Function()? transport;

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
    final data = {
      'request_id': id,
      'conversation_id': conversationId,
      'message': message,
      'intent': ?intent,
      if (itineraryId != null) 'context': {'itinerary_id': itineraryId},
    };
    final elapsed = Stopwatch()..start();
    const delays = [Duration(milliseconds: 500), Duration(milliseconds: 1500)];
    for (var attempt = 0; ; attempt++) {
      // A chat can sit idle longer than the tunnel's pooled connection.
      // Keep auth and locale interceptors but open a clean transport per send.
      final adapter = transport?.call();
      final client = adapter == null
          ? _client
          : _client.clone(httpClientAdapter: adapter);
      try {
        final response = await client.post<Map<String, dynamic>>(
          '/ai/chat',
          data: data,
          options: Options(receiveTimeout: aiReceiveTimeout),
        );
        return ChatSendResultDto.fromJson(
          response.data!['data'] as Map<String, dynamic>,
        );
      } on DioException catch (e) {
        final interrupted =
            e.type == DioExceptionType.connectionError ||
            (e.type == DioExceptionType.unknown &&
                (e.error is HttpException ||
                    e.error is SocketException ||
                    e.error is FormatException));
        final transient =
            interrupted ||
            const {
              DioExceptionType.connectionTimeout,
              DioExceptionType.sendTimeout,
              DioExceptionType.receiveTimeout,
            }.contains(e.type) ||
            const {502, 503, 504}.contains(e.response?.statusCode);
        // Give brief transport failures a second chance after the radio reconnects.
        // Never stack repeated long waits or retry rejected messages.
        if (!transient ||
            attempt >= delays.length ||
            (attempt > 0 && (!interrupted || elapsed.elapsed.inSeconds >= 8))) {
          rethrow;
        }
      } finally {
        if (adapter != null) client.close();
      }
      await Future<void>.delayed(delays[attempt]);
    }
  });
}
