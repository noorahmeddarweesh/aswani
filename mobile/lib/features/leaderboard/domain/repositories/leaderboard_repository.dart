import '../../../../core/result/result.dart';
import '../entities/leaderboard.dart';

abstract interface class LeaderboardRepository {
  Future<Result<Leaderboard>> getBoard(LeaderBoard board, LeaderPeriod period);
  Future<Result<LeaderDetail>> getEntry(
    LeaderBoard board,
    String id,
    LeaderPeriod period,
  );
}
