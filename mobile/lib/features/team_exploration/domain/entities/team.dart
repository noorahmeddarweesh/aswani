String _localized(String languageCode, String en, String ar) =>
    languageCode == 'ar' && ar.isNotEmpty ? ar : en;

enum TeamIcon {
  compass('compass'),
  landmark('landmark'),
  users('users'),
  gem('gem');

  const TeamIcon(this.wire);
  final String wire;

  static TeamIcon fromWire(String? value) => TeamIcon.values.firstWhere(
    (icon) => icon.wire == value,
    orElse: () => TeamIcon.compass,
  );
}

enum TeamVisibility {
  private('private'),
  public('public');

  const TeamVisibility(this.wire);
  final String wire;

  static TeamVisibility fromWire(String? value) =>
      TeamVisibility.values.firstWhere(
        (visibility) => visibility.wire == value,
        orElse: () => TeamVisibility.private,
      );
}

enum TeamRole {
  leader('leader'),
  member('member');

  const TeamRole(this.wire);
  final String wire;

  static TeamRole? fromWire(String? value) =>
      TeamRole.values.where((role) => role.wire == value).firstOrNull;
}

enum TeamQuestStatus {
  active('active'),
  completed('completed');

  const TeamQuestStatus(this.wire);
  final String wire;

  static TeamQuestStatus fromWire(String? value) =>
      TeamQuestStatus.values.firstWhere(
        (status) => status.wire == value,
        orElse: () => TeamQuestStatus.active,
      );
}

enum TeamQuestStepStatus {
  notStarted('not_started'),
  completed('completed');

  const TeamQuestStepStatus(this.wire);
  final String wire;

  static TeamQuestStepStatus fromWire(String? value) =>
      TeamQuestStepStatus.values.firstWhere(
        (status) => status.wire == value,
        orElse: () => TeamQuestStepStatus.notStarted,
      );
}

class ActiveTeamQuest {
  const ActiveTeamQuest({
    required this.questId,
    required this.titleEn,
    required this.titleAr,
    required this.completedSteps,
    required this.totalSteps,
  });

  final String questId;
  final String titleEn;
  final String titleAr;
  final int completedSteps;
  final int totalSteps;

  String title(String languageCode) =>
      _localized(languageCode, titleEn, titleAr);
}

class Team {
  const Team({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.visibility,
    required this.memberCount,
    required this.teamXp,
    required this.questsCompleted,
    required this.isSample,
    required this.isMember,
    required this.activeQuest,
  });

  final String id;
  final String name;
  final String? description;
  final TeamIcon icon;
  final TeamVisibility visibility;
  final int memberCount;
  final int teamXp;
  final int questsCompleted;
  final bool isSample;
  final bool isMember;
  final ActiveTeamQuest? activeQuest;
}

class TeamMember {
  const TeamMember({
    required this.userId,
    required this.name,
    required this.avatar,
    required this.role,
  });

  final String userId;
  final String name;
  final String? avatar;
  final TeamRole role;
}

enum TeamActivityType {
  teamCreated('team_created'),
  memberJoined('member_joined'),
  questStarted('quest_started'),
  questCompleted('quest_completed');

  const TeamActivityType(this.wire);
  final String wire;

  static TeamActivityType fromWire(String? value) =>
      TeamActivityType.values.firstWhere(
        (type) => type.wire == value,
        orElse: () => TeamActivityType.teamCreated,
      );
}

class TeamActivity {
  const TeamActivity({
    required this.id,
    required this.type,
    required this.messageEn,
    required this.messageAr,
    required this.createdAt,
  });

  final String id;
  final TeamActivityType type;
  final String messageEn;
  final String messageAr;
  final DateTime createdAt;

  String message(String languageCode) =>
      _localized(languageCode, messageEn, messageAr);
}

class TeamDetail extends Team {
  const TeamDetail({
    required super.id,
    required super.name,
    required super.description,
    required super.icon,
    required super.visibility,
    required super.memberCount,
    required super.teamXp,
    required super.questsCompleted,
    required super.isSample,
    required super.isMember,
    required super.activeQuest,
    required this.myRole,
    required this.members,
    required this.activity,
  });

  final TeamRole? myRole;
  final List<TeamMember> members;
  final List<TeamActivity> activity;
}

class QuestStep {
  const QuestStep({
    required this.id,
    required this.titleEn,
    required this.titleAr,
    this.status,
  });

  final String id;
  final String titleEn;
  final String titleAr;
  final TeamQuestStepStatus? status;

  String title(String languageCode) =>
      _localized(languageCode, titleEn, titleAr);
}

class Quest {
  const Quest({
    required this.id,
    required this.icon,
    required this.titleEn,
    required this.titleAr,
    required this.descriptionEn,
    required this.descriptionAr,
    required this.rewardXp,
    required this.badgeEn,
    required this.badgeAr,
    required this.steps,
  });

  final String id;
  final String icon;
  final String titleEn;
  final String titleAr;
  final String descriptionEn;
  final String descriptionAr;
  final int rewardXp;
  final String badgeEn;
  final String badgeAr;
  final List<QuestStep> steps;

  String title(String languageCode) =>
      _localized(languageCode, titleEn, titleAr);
  String description(String languageCode) =>
      _localized(languageCode, descriptionEn, descriptionAr);
  String badge(String languageCode) =>
      _localized(languageCode, badgeEn, badgeAr);
}

class TeamQuest extends Quest {
  const TeamQuest({
    required super.id,
    required super.icon,
    required super.titleEn,
    required super.titleAr,
    required super.descriptionEn,
    required super.descriptionAr,
    required super.rewardXp,
    required super.badgeEn,
    required super.badgeAr,
    required super.steps,
    required this.teamId,
    required this.teamName,
    required this.status,
    required this.completedSteps,
    required this.totalSteps,
    required this.simulationOnly,
  });

  final String teamId;
  final String teamName;
  final TeamQuestStatus status;
  final int completedSteps;
  final int totalSteps;
  final bool simulationOnly;
}

class TeamInviteCandidate {
  const TeamInviteCandidate({
    required this.userId,
    required this.name,
    required this.avatar,
  });

  final String userId;
  final String name;
  final String? avatar;
}

class TeamPage<T> {
  const TeamPage({
    required this.data,
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
  });

  final List<T> data;
  final int page;
  final int limit;
  final int total;
  final int totalPages;

  bool get hasMore => page < totalPages;
}

class TeamInvitationResult {
  const TeamInvitationResult({required this.sent, required this.skipped});

  final int sent;
  final List<String> skipped;
}

class TeamQuestReward {
  const TeamQuestReward({
    required this.teamXp,
    required this.badgeEn,
    required this.badgeAr,
  });

  final int teamXp;
  final String badgeEn;
  final String badgeAr;

  String badge(String languageCode) =>
      _localized(languageCode, badgeEn, badgeAr);
}

class TeamQuestCompletion {
  const TeamQuestCompletion({required this.team, required this.reward});

  final TeamDetail team;
  final TeamQuestReward reward;
}
