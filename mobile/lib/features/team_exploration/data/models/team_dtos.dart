import '../../../../core/pagination/paged.dart';
import '../../domain/entities/team.dart';

abstract final class TeamDtos {
  static Team team(Map<String, dynamic> json) => Team(
    id: json['id'] as String,
    name: json['name'] as String? ?? '',
    description: json['description'] as String?,
    icon: TeamIcon.fromWire(json['icon'] as String?),
    visibility: TeamVisibility.fromWire(json['visibility'] as String?),
    memberCount: json['member_count'] as int? ?? 0,
    teamXp: json['team_xp'] as int? ?? 0,
    questsCompleted: json['quests_completed'] as int? ?? 0,
    isSample: json['is_sample'] as bool? ?? false,
    isMember: json['is_member'] as bool? ?? false,
    activeQuest: json['active_quest'] is Map<String, dynamic>
        ? _activeQuest(json['active_quest'] as Map<String, dynamic>)
        : null,
  );

  static TeamDetail detail(Map<String, dynamic> json) {
    final base = team(json);
    return TeamDetail(
      id: base.id,
      name: base.name,
      description: base.description,
      icon: base.icon,
      visibility: base.visibility,
      memberCount: base.memberCount,
      teamXp: base.teamXp,
      questsCompleted: base.questsCompleted,
      isSample: base.isSample,
      isMember: base.isMember,
      activeQuest: base.activeQuest,
      myRole: TeamRole.fromWire(json['my_role'] as String?),
      members: [
        for (final item in json['members'] as List<dynamic>? ?? const [])
          _member(item as Map<String, dynamic>),
      ],
      activity: [
        for (final item in json['activity'] as List<dynamic>? ?? const [])
          _activity(item as Map<String, dynamic>),
      ],
    );
  }

  static Quest quest(Map<String, dynamic> json) => Quest(
    id: json['id'] as String,
    icon: json['icon'] as String? ?? 'compass',
    titleEn: json['title_en'] as String? ?? '',
    titleAr: json['title_ar'] as String? ?? '',
    descriptionEn: json['description_en'] as String? ?? '',
    descriptionAr: json['description_ar'] as String? ?? '',
    rewardXp: json['reward_xp'] as int? ?? 0,
    badgeEn: json['badge_en'] as String? ?? '',
    badgeAr: json['badge_ar'] as String? ?? '',
    steps: [
      for (final item in json['steps'] as List<dynamic>? ?? const [])
        _step(item as Map<String, dynamic>),
    ],
  );

  static TeamQuest teamQuest(Map<String, dynamic> json) => TeamQuest(
    id: json['id'] as String,
    icon: json['icon'] as String? ?? 'compass',
    titleEn: json['title_en'] as String? ?? '',
    titleAr: json['title_ar'] as String? ?? '',
    descriptionEn: json['description_en'] as String? ?? '',
    descriptionAr: json['description_ar'] as String? ?? '',
    rewardXp: json['reward_xp'] as int? ?? 0,
    badgeEn: json['badge_en'] as String? ?? '',
    badgeAr: json['badge_ar'] as String? ?? '',
    steps: [
      for (final item in json['steps'] as List<dynamic>? ?? const [])
        _step(item as Map<String, dynamic>),
    ],
    teamId: json['team_id'] as String,
    teamName: json['team_name'] as String? ?? '',
    status: TeamQuestStatus.fromWire(json['status'] as String?),
    completedSteps: json['completed_steps'] as int? ?? 0,
    totalSteps: json['total_steps'] as int? ?? 0,
    simulationOnly: json['simulation_only'] as bool? ?? false,
  );

  static TeamPage<T> page<T>(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) item,
  ) {
    final result = Paged.fromJson(json, item);
    final meta = json['meta'] as Map<String, dynamic>? ?? const {};
    return TeamPage(
      data: result.items,
      page: result.page,
      limit: meta['limit'] as int? ?? 20,
      total: result.total ?? result.items.length,
      totalPages: result.totalPages,
    );
  }

  static TeamInviteCandidate candidate(Map<String, dynamic> json) =>
      TeamInviteCandidate(
        userId: json['user_id'] as String,
        name: json['name'] as String? ?? '',
        avatar: json['avatar'] as String?,
      );

  static TeamInvitationResult invitationResult(Map<String, dynamic> json) =>
      TeamInvitationResult(
        sent: json['sent'] as int? ?? 0,
        skipped: [
          for (final id in json['skipped'] as List<dynamic>? ?? const [])
            id as String,
        ],
      );

  static TeamQuestCompletion completion(Map<String, dynamic> json) {
    final reward = json['reward'] as Map<String, dynamic>;
    return TeamQuestCompletion(
      team: detail(json['team'] as Map<String, dynamic>),
      reward: TeamQuestReward(
        teamXp: reward['team_xp'] as int? ?? 0,
        badgeEn: reward['badge_en'] as String? ?? '',
        badgeAr: reward['badge_ar'] as String? ?? '',
      ),
    );
  }

  static ActiveTeamQuest _activeQuest(Map<String, dynamic> json) =>
      ActiveTeamQuest(
        questId: json['quest_id'] as String,
        titleEn: json['title_en'] as String? ?? '',
        titleAr: json['title_ar'] as String? ?? '',
        completedSteps: json['completed_steps'] as int? ?? 0,
        totalSteps: json['total_steps'] as int? ?? 0,
      );

  static TeamMember _member(Map<String, dynamic> json) => TeamMember(
    userId: json['user_id'] as String,
    name: json['name'] as String? ?? '',
    avatar: json['avatar'] as String?,
    role: TeamRole.fromWire(json['role'] as String?) ?? TeamRole.member,
  );

  static TeamActivity _activity(Map<String, dynamic> json) => TeamActivity(
    id: json['id'] as String,
    type: TeamActivityType.fromWire(json['type'] as String?),
    messageEn: json['message_en'] as String? ?? '',
    messageAr: json['message_ar'] as String? ?? '',
    createdAt:
        DateTime.tryParse(json['created_at'] as String? ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0),
  );

  static QuestStep _step(Map<String, dynamic> json) => QuestStep(
    id: json['id'] as String,
    titleEn: json['title_en'] as String? ?? '',
    titleAr: json['title_ar'] as String? ?? '',
    status: json['status'] is String
        ? TeamQuestStepStatus.fromWire(json['status'] as String)
        : null,
  );
}
