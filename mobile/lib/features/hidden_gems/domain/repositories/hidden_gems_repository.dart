import '../../../../core/location/check_in.dart';
import '../../../../core/result/result.dart';
import '../entities/hidden_gem.dart';

abstract interface class HiddenGemsRepository {
  /// The list, the progress and the community tip.
  Future<Result<GemsHub>> getHub();
  Future<Result<HiddenGem>> getGem(String id);

  /// Reveals the next clue.
  Future<Result<HiddenGem>> revealClue(String id);

  /// Reveals the destination (every clue must be out).
  Future<Result<HiddenGem>> revealDestination(String id);
  Future<Result<GemCheckIn>> checkIn(String id, CheckInProof proof);
}
