import '../../../../core/result/result.dart';
import '../entities/challenge.dart';

abstract interface class ChallengesRepository {
  /// Today's and this week's challenges.
  Future<Result<List<Challenge>>> getChallenges();

  Future<Result<Challenge>> getChallenge(String id);

  Future<Result<Challenge>> start(String id);

  /// Logs one action; the challenge comes back with its new progress.
  Future<Result<Challenge>> logProgress(String id, ChallengeProof proof);

  Future<Result<ChallengeClaim>> claim(String id);
}
