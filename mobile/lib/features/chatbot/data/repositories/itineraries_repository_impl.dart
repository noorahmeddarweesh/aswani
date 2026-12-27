import '../../../../core/errors/app_exception.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/itinerary.dart';
import '../../domain/repositories/itineraries_repository.dart';
import '../datasources/itineraries_datasource.dart';
import '../mappers/itinerary_mapper.dart';

class ItinerariesRepositoryImpl implements ItinerariesRepository {
  ItinerariesRepositoryImpl(this._dataSource);

  final ItinerariesDataSource _dataSource;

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
  Future<Result<Itinerary>> getItinerary(String id) =>
      _guard(() async => (await _dataSource.getItinerary(id)).toEntity());

  @override
  Future<Result<Itinerary>> regenerate(String id, {String? instruction}) =>
      _guard(
        () async => (await _dataSource.regenerate(
          id,
          instruction: instruction,
        )).toEntity(),
      );

  @override
  Future<Result<ItineraryStop>> addStop(
    String id, {
    required String placeId,
    int? day,
    required StopPeriod period,
    int? position,
  }) => _guard(() async {
    final stop = await _dataSource.addStop(
      id,
      placeId: placeId,
      day: day,
      period: period.wire,
      position: position,
    );
    return stop.toEntity();
  });

  @override
  Future<Result<void>> deleteStop(String id, String stopId) =>
      _guard(() => _dataSource.deleteStop(id, stopId));

  @override
  Future<Result<ItineraryStop>> replaceStop(String id, String stopId) => _guard(
    () async => (await _dataSource.replaceStop(id, stopId)).toEntity(),
  );

  @override
  Future<Result<void>> setSaved(String id, {required bool saved}) =>
      _guard(() => _dataSource.setSaved(id, saved: saved));
}
