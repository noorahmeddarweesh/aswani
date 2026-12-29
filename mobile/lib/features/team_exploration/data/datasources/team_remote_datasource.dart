import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import 'team_datasource.dart';

class TeamRemoteDataSource implements TeamDataSource {
  TeamRemoteDataSource(this._client);

  final Dio _client;

  String _path(String id) => '/teams/${Uri.encodeComponent(id)}';

  @override
  Future<Map<String, dynamic>> getQuests() => apiCall(() async {
    final response = await _client.get<Map<String, dynamic>>('/teams/quests');
    return response.data!;
  });

  @override
  Future<Map<String, dynamic>> getMyTeams() => apiCall(() async {
    final response = await _client.get<Map<String, dynamic>>('/teams/mine');
    return response.data!;
  });

  @override
  Future<Map<String, dynamic>> getTeams({
    String? query,
    required int page,
    required int limit,
  }) => apiCall(() async {
    final response = await _client.get<Map<String, dynamic>>(
      '/teams',
      queryParameters: {'q': ?query, 'page': page, 'limit': limit},
    );
    return response.data!;
  });

  @override
  Future<Map<String, dynamic>> createTeam({
    required String name,
    String? description,
    required String icon,
    required String visibility,
  }) => apiCall(() async {
    final response = await _client.post<Map<String, dynamic>>(
      '/teams',
      data: {
        'name': name,
        'description': ?description,
        'icon': icon,
        'visibility': visibility,
      },
    );
    return response.data!;
  });

  @override
  Future<Map<String, dynamic>> getTeam(String id) => apiCall(() async {
    final response = await _client.get<Map<String, dynamic>>(_path(id));
    return response.data!;
  });

  @override
  Future<Map<String, dynamic>> joinTeam(String id) => apiCall(() async {
    final response = await _client.post<Map<String, dynamic>>(
      '${_path(id)}/join',
    );
    return response.data!;
  });

  @override
  Future<Map<String, dynamic>> getInviteCandidates(
    String teamId, {
    String? query,
    required int page,
    required int limit,
  }) => apiCall(() async {
    final response = await _client.get<Map<String, dynamic>>(
      '${_path(teamId)}/invite-candidates',
      queryParameters: {'q': ?query, 'page': page, 'limit': limit},
    );
    return response.data!;
  });

  @override
  Future<Map<String, dynamic>> sendInvitations(
    String teamId,
    List<String> userIds,
  ) => apiCall(() async {
    final response = await _client.post<Map<String, dynamic>>(
      '${_path(teamId)}/invitations',
      data: {'user_ids': userIds},
    );
    return response.data!;
  });

  @override
  Future<Map<String, dynamic>> startQuest(String teamId, String questId) =>
      apiCall(() async {
        final response = await _client.post<Map<String, dynamic>>(
          '${_path(teamId)}/quest',
          data: {'quest_id': questId},
        );
        return response.data!;
      });

  @override
  Future<Map<String, dynamic>> getActiveQuest(String teamId) =>
      apiCall(() async {
        final response = await _client.get<Map<String, dynamic>>(
          '${_path(teamId)}/quest',
        );
        return response.data!;
      });

  @override
  Future<Map<String, dynamic>> simulateCompleteQuest(String teamId) =>
      apiCall(() async {
        final response = await _client.post<Map<String, dynamic>>(
          '${_path(teamId)}/quest/simulate-complete',
        );
        return response.data!;
      });
}
