/// Hidden Gems endpoints (contract v0.4, Hidden Gems). JSON in, JSON out.
abstract interface class HiddenGemsDataSource {
  Future<List<Map<String, dynamic>>> getGems();
  Future<Map<String, dynamic>> getSummary();
  Future<Map<String, dynamic>> getGem(String id);
  Future<Map<String, dynamic>> revealClue(String id);
  Future<Map<String, dynamic>> revealDestination(String id);
  Future<Map<String, dynamic>> checkIn(String id, Map<String, dynamic> body);
}
