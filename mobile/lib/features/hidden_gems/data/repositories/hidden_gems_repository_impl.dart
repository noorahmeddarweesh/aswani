import '../../../../core/location/check_in.dart';
import '../../../../core/result/guard.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/hidden_gem.dart';
import '../../domain/repositories/hidden_gems_repository.dart';
import '../datasources/hidden_gems_datasource.dart';
import '../models/hidden_gem_dtos.dart';

class HiddenGemsRepositoryImpl implements HiddenGemsRepository {
  HiddenGemsRepositoryImpl(this._source);

  final HiddenGemsDataSource _source;

  @override
  Future<Result<GemsHub>> getHub() => guard(() async {
    // Future.wait rethrows the first error as it is, so guard keeps its code.
    final both = await Future.wait<Object>([
      _source.getGems(),
      _source.getSummary(),
    ]);
    return HiddenGemDtos.hub(
      both[0] as List<Map<String, dynamic>>,
      both[1] as Map<String, dynamic>,
    );
  });

  @override
  Future<Result<HiddenGem>> getGem(String id) =>
      guard(() async => HiddenGemDtos.gem(await _source.getGem(id)));

  @override
  Future<Result<HiddenGem>> revealClue(String id) =>
      guard(() async => HiddenGemDtos.gem(await _source.revealClue(id)));

  @override
  Future<Result<HiddenGem>> revealDestination(String id) =>
      guard(() async => HiddenGemDtos.gem(await _source.revealDestination(id)));

  @override
  Future<Result<GemCheckIn>> checkIn(String id, CheckInProof proof) =>
      guard(() async {
        final j = await _source.checkIn(id, proof.toJson());
        return GemCheckIn(
          gem: HiddenGemDtos.gem(j['gem'] as Map<String, dynamic>),
          xpAwarded: j['xp_awarded'] as int? ?? 0,
        );
      });
}
