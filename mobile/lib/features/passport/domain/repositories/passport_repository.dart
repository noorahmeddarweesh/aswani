import '../../../../core/location/check_in.dart';
import '../../../../core/result/result.dart';
import '../entities/passport.dart';

abstract interface class PassportRepository {
  Future<Result<PassportSummary>> getSummary();

  /// All stamps of one collection, collected or not.
  Future<Result<List<Stamp>>> getStamps(StampCategory category);
  Future<Result<Stamp>> getStamp(String id);
  Future<Result<List<Achievement>>> getAchievements();
  Future<Result<StampCheckIn>> checkIn(String stampId, CheckInProof proof);
}
