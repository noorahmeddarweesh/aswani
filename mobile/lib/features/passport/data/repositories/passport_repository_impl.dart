import '../../../../core/location/check_in.dart';
import '../../../../core/result/guard.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/passport.dart';
import '../../domain/repositories/passport_repository.dart';
import '../datasources/passport_datasource.dart';
import '../models/passport_dtos.dart';

class PassportRepositoryImpl implements PassportRepository {
  PassportRepositoryImpl(this._source);

  final PassportDataSource _source;

  @override
  Future<Result<PassportSummary>> getSummary() =>
      guard(() async => PassportDtos.summary(await _source.getSummary()));

  @override
  Future<Result<List<Stamp>>> getStamps(StampCategory category) => guard(
    () async => [
      for (final j in await _source.getStamps(category.wire))
        PassportDtos.stamp(j),
    ],
  );

  @override
  Future<Result<Stamp>> getStamp(String id) =>
      guard(() async => PassportDtos.stamp(await _source.getStamp(id)));

  @override
  Future<Result<List<Achievement>>> getAchievements() => guard(
    () async => [
      for (final j in await _source.getAchievements())
        PassportDtos.achievement(j),
    ],
  );

  @override
  Future<Result<StampCheckIn>> checkIn(String stampId, CheckInProof proof) =>
      guard(
        () async => PassportDtos.checkIn(
          await _source.checkIn(stampId, proof.toJson()),
        ),
      );
}
