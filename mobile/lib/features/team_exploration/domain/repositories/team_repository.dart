import '../../../../core/result/result.dart';
import '../entities/team.dart';

abstract interface class TeamRepository {
  Future<Result<List<Quest>>> getQuests();
  Future<Result<List<Team>>> getMyTeams();
  Future<Result<TeamPage<Team>>> getTeams({
    String? query,
    int page = 1,
    int limit = 20,
  });
  Future<Result<TeamDetail>> createTeam({
    required String name,
    String? description,
    TeamIcon icon = TeamIcon.compass,
    TeamVisibility visibility = TeamVisibility.private,
  });
  Future<Result<TeamDetail>> getTeam(String id);
  Future<Result<TeamDetail>> joinTeam(String id);
  Future<Result<TeamPage<TeamInviteCandidate>>> getInviteCandidates(
    String teamId, {
    String? query,
    int page = 1,
    int limit = 20,
  });
  Future<Result<TeamInvitationResult>> sendInvitations(
    String teamId,
    List<String> userIds,
  );
  Future<Result<TeamQuest>> startQuest(String teamId, String questId);
  Future<Result<TeamQuest>> getActiveQuest(String teamId);
  Future<Result<TeamQuestCompletion>> simulateCompleteQuest(String teamId);
}
