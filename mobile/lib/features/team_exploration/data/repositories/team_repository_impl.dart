import '../../../../core/result/guard.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/team.dart';
import '../../domain/repositories/team_repository.dart';
import '../datasources/team_datasource.dart';
import '../models/team_dtos.dart';

class TeamRepositoryImpl implements TeamRepository {
  TeamRepositoryImpl(this._source);

  final TeamDataSource _source;

  List<Map<String, dynamic>> _items(Map<String, dynamic> response) => [
    for (final item in response['data'] as List<dynamic>? ?? const [])
      item as Map<String, dynamic>,
  ];

  @override
  Future<Result<List<Quest>>> getQuests() => guard(
    () async => _items(await _source.getQuests()).map(TeamDtos.quest).toList(),
  );

  @override
  Future<Result<List<Team>>> getMyTeams() => guard(
    () async => _items(await _source.getMyTeams()).map(TeamDtos.team).toList(),
  );

  @override
  Future<Result<TeamPage<Team>>> getTeams({
    String? query,
    int page = 1,
    int limit = 20,
  }) => guard(
    () async => TeamDtos.page(
      await _source.getTeams(query: query, page: page, limit: limit),
      TeamDtos.team,
    ),
  );

  @override
  Future<Result<TeamDetail>> createTeam({
    required String name,
    String? description,
    TeamIcon icon = TeamIcon.compass,
    TeamVisibility visibility = TeamVisibility.private,
  }) => guard(
    () async => TeamDtos.detail(
      (await _source.createTeam(
            name: name,
            description: description,
            icon: icon.wire,
            visibility: visibility.wire,
          ))['data']
          as Map<String, dynamic>,
    ),
  );

  @override
  Future<Result<TeamDetail>> getTeam(String id) => guard(
    () async => TeamDtos.detail(
      (await _source.getTeam(id))['data'] as Map<String, dynamic>,
    ),
  );

  @override
  Future<Result<TeamDetail>> joinTeam(String id) => guard(
    () async => TeamDtos.detail(
      (await _source.joinTeam(id))['data'] as Map<String, dynamic>,
    ),
  );

  @override
  Future<Result<TeamPage<TeamInviteCandidate>>> getInviteCandidates(
    String teamId, {
    String? query,
    int page = 1,
    int limit = 20,
  }) => guard(
    () async => TeamDtos.page(
      await _source.getInviteCandidates(
        teamId,
        query: query,
        page: page,
        limit: limit,
      ),
      TeamDtos.candidate,
    ),
  );

  @override
  Future<Result<TeamInvitationResult>> sendInvitations(
    String teamId,
    List<String> userIds,
  ) => guard(
    () async => TeamDtos.invitationResult(
      (await _source.sendInvitations(teamId, userIds))['data']
          as Map<String, dynamic>,
    ),
  );

  @override
  Future<Result<TeamQuest>> startQuest(String teamId, String questId) => guard(
    () async => TeamDtos.teamQuest(
      (await _source.startQuest(teamId, questId))['data']
          as Map<String, dynamic>,
    ),
  );

  @override
  Future<Result<TeamQuest>> getActiveQuest(String teamId) => guard(
    () async => TeamDtos.teamQuest(
      (await _source.getActiveQuest(teamId))['data'] as Map<String, dynamic>,
    ),
  );

  @override
  Future<Result<TeamQuestCompletion>> simulateCompleteQuest(String teamId) =>
      guard(
        () async => TeamDtos.completion(
          (await _source.simulateCompleteQuest(teamId))['data']
              as Map<String, dynamic>,
        ),
      );
}
