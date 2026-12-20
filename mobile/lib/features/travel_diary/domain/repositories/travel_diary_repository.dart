import '../../../../core/pagination/paged.dart';
import '../../../../core/result/result.dart';
import '../entities/memory.dart';

abstract interface class TravelDiaryRepository {
  Future<Result<DiarySummary>> getSummary();

  /// Newest visit first.
  Future<Result<Paged<Memory>>> getMemories({int page = 1});
  Future<Result<Memory>> getMemory(String id);
  Future<Result<Memory>> create(MemoryDraft draft);
  Future<Result<Memory>> update(String id, MemoryDraft draft);
  Future<Result<void>> delete(String id);
}
