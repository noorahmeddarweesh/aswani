abstract interface class TeamDataSource {
  Future<Map<String, dynamic>> getQuests();
  Future<Map<String, dynamic>> getMyTeams();
  Future<Map<String, dynamic>> getTeams({
    String? query,
    required int page,
    required int limit,
  });
  Future<Map<String, dynamic>> createTeam({
    required String name,
    String? description,
    required String icon,
    required String visibility,
  });
  Future<Map<String, dynamic>> getTeam(String id);
  Future<Map<String, dynamic>> joinTeam(String id);
  Future<Map<String, dynamic>> getInviteCandidates(
    String teamId, {
    String? query,
    required int page,
    required int limit,
  });
  Future<Map<String, dynamic>> sendInvitations(
    String teamId,
    List<String> userIds,
  );
  Future<Map<String, dynamic>> startQuest(String teamId, String questId);
  Future<Map<String, dynamic>> getActiveQuest(String teamId);
  Future<Map<String, dynamic>> simulateCompleteQuest(String teamId);
}
