abstract interface class RewardsDataSource {
  Future<Map<String, dynamic>> getSummary();
  Future<Map<String, dynamic>> getRewards({
    String? category,
    required int page,
    required int limit,
  });
  Future<Map<String, dynamic>> getReward(String id);
  Future<Map<String, dynamic>> redeem(String id, String idempotencyKey);
  Future<Map<String, dynamic>> getRedemptions({
    required String status,
    required int page,
    required int limit,
  });
  Future<Map<String, dynamic>> useRedemption(String id);
}
