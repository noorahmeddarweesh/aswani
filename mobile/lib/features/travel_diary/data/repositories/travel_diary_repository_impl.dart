import '../../../../core/pagination/paged.dart';
import '../../../../core/result/guard.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/memory.dart';
import '../../domain/repositories/travel_diary_repository.dart';
import '../datasources/travel_diary_datasource.dart';
import '../models/memory_dto.dart';

class TravelDiaryRepositoryImpl implements TravelDiaryRepository {
  TravelDiaryRepositoryImpl(this._source);

  final TravelDiaryDataSource _source;

  @override
  Future<Result<DiarySummary>> getSummary() =>
      guard(() async => MemoryDto.summary(await _source.getSummary()));

  @override
  Future<Result<Paged<Memory>>> getMemories({int page = 1}) => guard(
    () async => (await _source.getMemories(page: page)).map(MemoryDto.memory),
  );

  @override
  Future<Result<Memory>> getMemory(String id) =>
      guard(() async => MemoryDto.memory(await _source.getMemory(id)));

  @override
  Future<Result<Memory>> create(MemoryDraft draft) => guard(
    () async => MemoryDto.memory(
      await _source.create(MemoryDto.fields(draft), draft.newPhotos),
    ),
  );

  @override
  Future<Result<Memory>> update(String id, MemoryDraft draft) => guard(
    () async => MemoryDto.memory(
      await _source.update(
        id,
        MemoryDto.fields(draft, editing: true),
        draft.newPhotos,
      ),
    ),
  );

  @override
  Future<Result<void>> delete(String id) =>
      guard(() async => _source.delete(id));
}
