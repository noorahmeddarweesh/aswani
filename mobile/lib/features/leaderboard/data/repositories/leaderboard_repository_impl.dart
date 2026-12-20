import '../../../../core/result/guard.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/leaderboard.dart';
import '../../domain/repositories/leaderboard_repository.dart';
import '../datasources/leaderboard_datasource.dart';
import '../models/leaderboard_dtos.dart';

class LeaderboardRepositoryImpl implements LeaderboardRepository {
  LeaderboardRepositoryImpl(this._source);

  final LeaderboardDataSource _source;

  @override
  Future<Result<Leaderboard>> getBoard(
    LeaderBoard board,
    LeaderPeriod period,
  ) => guard(
    () async =>
        LeaderboardDtos.board(await _source.getBoard(board.wire, period.wire)),
  );

  @override
  Future<Result<LeaderDetail>> getEntry(
    LeaderBoard board,
    String id,
    LeaderPeriod period,
  ) => guard(
    () async => LeaderboardDtos.detail(
      await _source.getEntry(board.wire, id, period.wire),
    ),
  );
}
