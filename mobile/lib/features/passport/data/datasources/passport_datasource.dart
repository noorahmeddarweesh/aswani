/// Passport endpoints (contract v0.4, Passport). JSON in, JSON out.
abstract interface class PassportDataSource {
  Future<Map<String, dynamic>> getSummary();
  Future<List<Map<String, dynamic>>> getStamps(String category);
  Future<Map<String, dynamic>> getStamp(String id);
  Future<List<Map<String, dynamic>>> getAchievements();
  Future<Map<String, dynamic>> checkIn(String id, Map<String, dynamic> body);
}
