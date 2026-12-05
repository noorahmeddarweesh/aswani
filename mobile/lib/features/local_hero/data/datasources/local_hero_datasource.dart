/// Local Hero endpoint (contract v0.4, Local Hero). JSON in, JSON out.
abstract interface class LocalHeroDataSource {
  Future<Map<String, dynamic>> getJourney();
}
