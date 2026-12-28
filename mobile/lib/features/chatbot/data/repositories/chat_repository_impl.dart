import '../../../../core/errors/app_exception.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/chat.dart';
import '../../domain/repositories/chat_repository.dart';
import '../datasources/chat_datasource.dart';
import '../mappers/chat_mapper.dart';

class ChatRepositoryImpl implements ChatRepository {
  ChatRepositoryImpl(this._dataSource);

  final ChatDataSource _dataSource;

  Future<Result<T>> _guard<T>(Future<T> Function() call) async {
    try {
      return Result.success(await call());
    } on AppException catch (e) {
      return Result.failure(Failure.fromException(e));
    } on Object {
      return const Result.failure(Failure.unknown);
    }
  }

  @override
  Future<Result<Conversation>> getConversation(String id) =>
      _guard(() async => (await _dataSource.getConversation(id)).toEntity());

  @override
  Future<Result<Conversation>> getLatestConversation() => _guard(
    () async => (await _dataSource.getLatestConversation()).toEntity(),
  );

  @override
  Future<Result<ChatSendResult>> sendMessage({
    String? requestId,
    String? conversationId,
    required String message,
    String? intent,
    String? itineraryId,
  }) => _guard(() async {
    final result = await _dataSource.sendMessage(
      requestId: requestId,
      conversationId: conversationId,
      message: message,
      intent: intent,
      itineraryId: itineraryId,
    );
    return result.toEntity();
  });
}
