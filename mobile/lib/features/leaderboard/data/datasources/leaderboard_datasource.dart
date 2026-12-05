/// Leaderboard endpoints (contract v0.4, Leaderboard). JSON in, JSON out.
abstract interface class LeaderboardDataSource {
  Future<Map<String, dynamic>> getBoard(String board, String period);
  Future<Map<String, dynamic>> getEntry(String board, String id, String period);
}
