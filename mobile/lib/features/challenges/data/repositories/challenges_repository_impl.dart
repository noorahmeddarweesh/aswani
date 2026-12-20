import '../../../../core/errors/app_exception.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/result/guard.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/challenge.dart';
import '../../domain/repositories/challenges_repository.dart';
import '../datasources/challenges_datasource.dart';
import '../models/challenge_dto.dart';

class ChallengesRepositoryImpl implements ChallengesRepository {
  ChallengesRepositoryImpl(this._source);

  final ChallengesDataSource _source;

  Challenge _map(Map<String, dynamic> j) => ChallengeDto(j).toEntity();

  @override
  Future<Result<List<Challenge>>> getChallenges() => guard(
    () async => [for (final j in await _source.getChallenges()) _map(j)],
  );

  @override
  Future<Result<Challenge>> getChallenge(String id) =>
      guard(() async => _map(await _source.getChallenge(id)));

  @override
  Future<Result<Challenge>> start(String id) =>
      guard(() async => _map(await _source.start(id)));

  @override
  Future<Result<Challenge>> logProgress(String id, ChallengeProof proof) =>
      guard(() async {
        final json = switch (proof) {
          VisitProof(:final placeId) => await _source.logProgress(
            id,
            placeId: placeId,
          ),
          PhotoProof(:final photo) => await _source.logProgress(
            id,
            photo: photo,
          ),
          ReviewProof(:final text) => await _source.logProgress(
            id,
            text: text.trim(),
          ),
        };
        return _map(json);
      });

  @override
  Future<Result<ChallengeClaim>> claim(String id) => guard(() async {
    final json = await _source.claim(id);
    final challenge = json['challenge'];
    if (challenge is! Map<String, dynamic>) {
      throw const AppException(code: ErrorCodes.unknown);
    }
    return ChallengeClaim(
      challenge: _map(challenge),
      xpAwarded: json['xp_awarded'] as int? ?? 0,
    );
  });
}
