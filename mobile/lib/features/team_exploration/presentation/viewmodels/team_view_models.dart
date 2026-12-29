import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/result/result.dart';
import '../../domain/entities/team.dart';
import '../../team_exploration_providers.dart';

T _value<T>(Result<T> result) => switch (result) {
  Success(:final value) => value,
  Error(:final failure) => throw failure,
};

final teamQuestsProvider = FutureProvider.autoDispose<List<Quest>>(
  (ref) async => _value(await ref.read(teamRepositoryProvider).getQuests()),
);

final myTeamsProvider = FutureProvider.autoDispose<List<Team>>(
  (ref) async => _value(await ref.read(teamRepositoryProvider).getMyTeams()),
);

final publicTeamsProvider = FutureProvider.autoDispose
    .family<TeamPage<Team>, (String, int, int)>((ref, query) async {
      return _value(
        await ref
            .read(teamRepositoryProvider)
            .getTeams(query: query.$1, page: query.$2, limit: query.$3),
      );
    });

final teamInviteCandidatesProvider = FutureProvider.autoDispose
    .family<TeamPage<TeamInviteCandidate>, (String, String, int, int)>(
      (ref, query) async => _value(
        await ref
            .read(teamRepositoryProvider)
            .getInviteCandidates(
              query.$1,
              query: query.$2,
              page: query.$3,
              limit: query.$4,
            ),
      ),
    );

final teamActiveQuestProvider = FutureProvider.autoDispose
    .family<TeamQuest, String>(
      (ref, id) async =>
          _value(await ref.read(teamRepositoryProvider).getActiveQuest(id)),
    );

class TeamCreateViewModel extends AsyncNotifier<TeamDetail?> {
  @override
  Future<TeamDetail?> build() async => null;

  Future<Result<TeamDetail>> create({
    required String name,
    String? description,
    required TeamIcon icon,
    required TeamVisibility visibility,
  }) async {
    state = const AsyncLoading();
    final result = await ref
        .read(teamRepositoryProvider)
        .createTeam(
          name: name,
          description: description,
          icon: icon,
          visibility: visibility,
        );
    if (!ref.mounted) return result;
    switch (result) {
      case Success(:final value):
        state = AsyncData(value);
        ref.invalidate(myTeamsProvider);
      case Error():
        state = const AsyncData(null);
    }
    return result;
  }
}

final teamCreateViewModelProvider =
    AsyncNotifierProvider.autoDispose<TeamCreateViewModel, TeamDetail?>(
      TeamCreateViewModel.new,
    );

class TeamDetailViewModel extends AsyncNotifier<TeamDetail> {
  TeamDetailViewModel(this.id);

  final String id;

  @override
  Future<TeamDetail> build() async =>
      _value(await ref.read(teamRepositoryProvider).getTeam(id));

  Future<String?> join() async {
    final result = await ref.read(teamRepositoryProvider).joinTeam(id);
    if (!ref.mounted) return null;
    switch (result) {
      case Success(:final value):
        state = AsyncData(value);
        ref.invalidate(myTeamsProvider);
        ref.invalidate(publicTeamsProvider);
        return null;
      case Error(:final failure):
        return failure.code;
    }
  }

  Future<Result<TeamQuest>> startQuest(String questId) async {
    final result = await ref
        .read(teamRepositoryProvider)
        .startQuest(id, questId);
    if (result case Success()) {
      ref.invalidateSelf();
      ref.invalidate(teamActiveQuestProvider(id));
    }
    return result;
  }

  Future<Result<TeamInvitationResult>> invite(List<String> userIds) =>
      ref.read(teamRepositoryProvider).sendInvitations(id, userIds);

  Future<Result<TeamQuestCompletion>> simulateCompleteQuest() async {
    final result = await ref
        .read(teamRepositoryProvider)
        .simulateCompleteQuest(id);
    if (!ref.mounted) return result;
    if (result case Success(:final value)) {
      state = AsyncData(value.team);
      ref.invalidate(myTeamsProvider);
      ref.invalidate(teamActiveQuestProvider(id));
    }
    return result;
  }
}

final teamDetailViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<TeamDetailViewModel, TeamDetail, String>(TeamDetailViewModel.new);
