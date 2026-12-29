import '../../../../core/errors/app_exception.dart';
import '../../../../core/errors/failure.dart';
import '../../domain/entities/team.dart';
import 'team_datasource.dart';

class TeamMockDataSource implements TeamDataSource {
  TeamMockDataSource({
    this.delay = const Duration(milliseconds: 400),
    this.userId = 'u_laila',
    this.userName = 'Laila Hassan',
    this.simulationEnabled = true,
  }) {
    _seedTeams();
  }

  final Duration delay;
  final String userId;
  final String userName;
  final bool simulationEnabled;
  final Map<String, _TeamRecord> _teams = {};
  final Map<String, Quest> _quests = {
    for (final quest in _featuredQuests) quest.id: quest,
  };
  final List<TeamInviteCandidate> _candidates = const [
    TeamInviteCandidate(userId: 'u_omar', name: 'Omar Ali', avatar: null),
    TeamInviteCandidate(
      userId: 'u_mariam',
      name: 'Mariam Hassan',
      avatar: null,
    ),
    TeamInviteCandidate(userId: 'u_sara', name: 'Sara Mahmoud', avatar: null),
    TeamInviteCandidate(userId: 'u_ahmed', name: 'Ahmed Salem', avatar: null),
  ];

  static const List<String> _stepTitles = [
    'Plan the route together',
    'Log the sample experience',
    'Review member contributions',
  ];
  static const List<String> _stepTitlesAr = [
    'خططوا للمسار معًا',
    'سجّلوا التجربة النموذجية',
    'راجعوا مساهمات الأعضاء',
  ];
  static final List<Quest> _featuredQuests = [
    Quest(
      id: 'q_footsteps',
      icon: 'compass',
      titleEn: 'Three footsteps into history',
      titleAr: 'ثلاث خطوات في قلب التاريخ',
      descriptionEn: 'Explore a story from Aswan together, from the first idea to the final reflection.',
      descriptionAr:
          'اكتشفوا حكاية من أسوان معًا، من الفكرة الأولى حتى التأمل الأخير.',
      rewardXp: 300,
      badgeEn: 'Co-op Exploration badge',
      badgeAr: 'شارة الاستكشاف التعاوني',
      steps: [
        QuestStep(
          id: 'step_1',
          titleEn: _stepTitles[0],
          titleAr: _stepTitlesAr[0],
        ),
        QuestStep(
          id: 'step_2',
          titleEn: _stepTitles[1],
          titleAr: _stepTitlesAr[1],
        ),
        QuestStep(
          id: 'step_3',
          titleEn: _stepTitles[2],
          titleAr: _stepTitlesAr[2],
        ),
      ],
    ),
    Quest(
      id: 'q_gems',
      icon: 'gem',
      titleEn: 'Two gems, one team',
      titleAr: 'جوهرتان وفريق واحد',
      descriptionEn: 'Follow two hidden-gem clues and bring your discoveries back to the team.',
      descriptionAr:
          'اتبعوا دليلين لاكتشاف جوهرتين خفيتين وشاركوا اكتشافاتكم مع الفريق.',
      rewardXp: 300,
      badgeEn: 'Co-op Exploration badge',
      badgeAr: 'شارة الاستكشاف التعاوني',
      steps: [
        QuestStep(
          id: 'step_1',
          titleEn: _stepTitles[0],
          titleAr: _stepTitlesAr[0],
        ),
        QuestStep(
          id: 'step_2',
          titleEn: _stepTitles[1],
          titleAr: _stepTitlesAr[1],
        ),
        QuestStep(
          id: 'step_3',
          titleEn: _stepTitles[2],
          titleAr: _stepTitlesAr[2],
        ),
      ],
    ),
    Quest(
      id: 'q_nubian',
      icon: 'landmark',
      titleEn: 'A Nubian cultural experience',
      titleAr: 'تجربة ثقافية نوبية',
      descriptionEn:
          'Discover Nubian heritage through a shared cultural experience.',
      descriptionAr: 'اكتشفوا التراث النوبي من خلال تجربة ثقافية مشتركة.',
      rewardXp: 300,
      badgeEn: 'Co-op Exploration badge',
      badgeAr: 'شارة الاستكشاف التعاوني',
      steps: [
        QuestStep(
          id: 'step_1',
          titleEn: _stepTitles[0],
          titleAr: _stepTitlesAr[0],
        ),
        QuestStep(
          id: 'step_2',
          titleEn: _stepTitles[1],
          titleAr: _stepTitlesAr[1],
        ),
        QuestStep(
          id: 'step_3',
          titleEn: _stepTitles[2],
          titleAr: _stepTitlesAr[2],
        ),
      ],
    ),
    Quest(
      id: 'q_nile',
      icon: 'compass',
      titleEn: 'Together along the Nile',
      titleAr: 'معًا على ضفاف النيل',
      descriptionEn: 'Trace a shared path along the Nile and reflect on the places you find.',
      descriptionAr: 'ارسموا مسارًا مشتركًا على ضفاف النيل وتأملوا الأماكن التي تكتشفونها.',
      rewardXp: 300,
      badgeEn: 'Co-op Exploration badge',
      badgeAr: 'شارة الاستكشاف التعاوني',
      steps: [
        QuestStep(
          id: 'step_1',
          titleEn: _stepTitles[0],
          titleAr: _stepTitlesAr[0],
        ),
        QuestStep(
          id: 'step_2',
          titleEn: _stepTitles[1],
          titleAr: _stepTitlesAr[1],
        ),
        QuestStep(
          id: 'step_3',
          titleEn: _stepTitles[2],
          titleAr: _stepTitlesAr[2],
        ),
      ],
    ),
  ];

  Future<void> _wait() => Future<void>.delayed(delay);

  void _seedTeams() {
    final footsteps = _teamQuest(
      _quests['q_footsteps']!,
      't_nile',
      'Nile Friends',
    ).copyWithProgress(1);
    final nubian = _teamQuest(
      _quests['q_nubian']!,
      't_nubia',
      'Nubian Explorers',
    ).copyWithProgress(2);
    _teams['t_nile'] = _TeamRecord(
      id: 't_nile',
      name: 'Nile Friends',
      description: 'Friends finding new stories along the river.',
      icon: TeamIcon.compass,
      visibility: TeamVisibility.public,
      isSample: true,
      members: [
        _member('u_mariam', 'Mariam Hassan', TeamRole.leader),
        _member('u_omar', 'Omar Ali'),
        _member('u_sara', 'Sara Mahmoud'),
        _member('u_youssef', 'Youssef Nouby'),
      ],
      teamXp: 450,
      questsCompleted: 1,
      activeQuest: footsteps,
      activity: [
        _activity(
          'activity_nile_created',
          TeamActivityType.teamCreated,
          'Nile Friends started exploring together.',
          'بدأ فريق أصدقاء النيل الاستكشاف معًا.',
        ),
        _activity(
          'activity_nile_quest',
          TeamActivityType.questStarted,
          'Nile Friends started Three footsteps into history.',
          'بدأ فريق أصدقاء النيل مهمة ثلاث خطوات في قلب التاريخ.',
        ),
      ],
    );
    _teams['t_nubia'] = _TeamRecord(
      id: 't_nubia',
      name: 'Nubian Explorers',
      description: 'Sharing the stories and traditions of Nubia.',
      icon: TeamIcon.landmark,
      visibility: TeamVisibility.public,
      isSample: true,
      members: [
        _member('u_karim', 'Karim Adel', TeamRole.leader),
        _member('u_nada', 'Nada Fathy'),
        _member('u_omar', 'Omar Ali'),
        _member('u_sara', 'Sara Mahmoud'),
        _member('u_amira', 'Amira Hassan'),
        _member('u_youssef', 'Youssef Nouby'),
      ],
      teamXp: 900,
      questsCompleted: 2,
      activeQuest: nubian,
      activity: [
        _activity(
          'activity_nubia_created',
          TeamActivityType.teamCreated,
          'Nubian Explorers started sharing local stories.',
          'بدأ فريق مستكشفو النوبة مشاركة الحكايات المحلية.',
        ),
        _activity(
          'activity_nubia_quest',
          TeamActivityType.questStarted,
          'Nubian Explorers started A Nubian cultural experience.',
          'بدأ فريق مستكشفو النوبة مهمة تجربة ثقافية نوبية.',
        ),
      ],
    );
  }

  @override
  Future<Map<String, dynamic>> getQuests() async {
    await _wait();
    return {
      'data': [for (final quest in _quests.values) _questJson(quest)],
    };
  }

  @override
  Future<Map<String, dynamic>> getMyTeams() async {
    await _wait();
    return {
      'data': [
        for (final team in _teams.values.where((team) => team.isMember))
          team.toJson(),
      ],
    };
  }

  @override
  Future<Map<String, dynamic>> getTeams({
    String? query,
    required int page,
    required int limit,
  }) async {
    await _wait();
    _validatePage(page, limit);
    final normalizedQuery = query?.trim().toLowerCase() ?? '';
    final teams = _teams.values
        .where(
          (team) =>
              team.visibility == TeamVisibility.public &&
              team.name.toLowerCase().contains(normalizedQuery),
        )
        .toList();
    return _page(teams.map((team) => team.toJson()).toList(), page, limit);
  }

  @override
  Future<Map<String, dynamic>> createTeam({
    required String name,
    String? description,
    required String icon,
    required String visibility,
  }) async {
    await _wait();
    final trimmedName = name.trim();
    final trimmedDescription = description?.trim();
    final selectedIcon = TeamIcon.values
        .where((value) => value.wire == icon)
        .firstOrNull;
    final selectedVisibility = TeamVisibility.values
        .where((value) => value.wire == visibility)
        .firstOrNull;
    if (trimmedName.length < 2 || trimmedName.length > 40) {
      throw const AppException(
        code: ErrorCodes.validation,
        message: 'Team name must be between 2 and 40 characters.',
        statusCode: 422,
        details: {'name': 'INVALID'},
      );
    }
    if ((trimmedDescription?.length ?? 0) > 140) {
      throw const AppException(
        code: ErrorCodes.validation,
        message: 'Team description must not exceed 140 characters.',
        statusCode: 422,
        details: {'description': 'INVALID'},
      );
    }
    if (selectedIcon == null || selectedVisibility == null) {
      throw const AppException(
        code: ErrorCodes.validation,
        message: 'Invalid team icon or visibility.',
        statusCode: 422,
        details: {'icon': 'INVALID', 'visibility': 'INVALID'},
      );
    }

    final id = 't_created_${_teams.length + 1}';
    final record = _TeamRecord(
      id: id,
      name: trimmedName,
      description: trimmedDescription?.isEmpty ?? true
          ? null
          : trimmedDescription,
      icon: selectedIcon,
      visibility: selectedVisibility,
      isSample: false,
      members: [_member(userId, userName, TeamRole.leader)],
      myRole: TeamRole.leader,
      isMember: true,
      activity: [
        _activity(
          '${id}_created',
          TeamActivityType.teamCreated,
          '$userName created $trimmedName.',
          'أنشأ $userName فريق $trimmedName.',
        ),
      ],
    );
    _teams[id] = record;
    return {'data': record.toDetailJson()};
  }

  @override
  Future<Map<String, dynamic>> getTeam(String id) async {
    await _wait();
    final team = _teams[id];
    if (team == null) _notFound();
    return {'data': team!.toDetailJson()};
  }

  @override
  Future<Map<String, dynamic>> joinTeam(String id) async {
    await _wait();
    final team = _teams[id];
    if (team == null) _notFound();
    if (team!.isMember) {
      throw const AppException(
        code: ErrorCodes.alreadyMember,
        message: 'The current user is already a team member.',
        statusCode: 409,
      );
    }
    if (team.visibility != TeamVisibility.public) {
      throw const AppException(
        code: ErrorCodes.teamPrivate,
        message: 'Private teams cannot be joined from public listings.',
        statusCode: 403,
      );
    }
    team
      ..isMember = true
      ..myRole = TeamRole.member
      ..members.add(_member(userId, userName))
      ..addActivity(
        TeamActivityType.memberJoined,
        '$userName joined ${team.name}.',
        'انضم $userName إلى فريق ${team.name}.',
      );
    return {'data': team.toDetailJson()};
  }

  @override
  Future<Map<String, dynamic>> getInviteCandidates(
    String teamId, {
    String? query,
    required int page,
    required int limit,
  }) async {
    await _wait();
    _validatePage(page, limit);
    final team = _requireLeader(teamId);
    final normalizedQuery = query?.trim().toLowerCase() ?? '';
    final candidates = _candidates
        .where(
          (candidate) =>
              !team.members.any(
                (member) => member.userId == candidate.userId,
              ) &&
              candidate.name.toLowerCase().contains(normalizedQuery),
        )
        .toList();
    return _page(
      [
        for (final candidate in candidates)
          {
            'user_id': candidate.userId,
            'name': candidate.name,
            'avatar': candidate.avatar,
          },
      ],
      page,
      limit,
    );
  }

  @override
  Future<Map<String, dynamic>> sendInvitations(
    String teamId,
    List<String> userIds,
  ) async {
    await _wait();
    final team = _requireLeader(teamId);
    if (userIds.isEmpty || userIds.length > 10) {
      throw const AppException(
        code: ErrorCodes.validation,
        message: 'Choose between 1 and 10 invitees.',
        statusCode: 422,
        details: {'user_ids': 'INVALID'},
      );
    }
    var sent = 0;
    final skipped = <String>[];
    for (final id in userIds) {
      final candidateExists = _candidates.any(
        (candidate) => candidate.userId == id,
      );
      final alreadyMember = team.members.any((member) => member.userId == id);
      if (!candidateExists || alreadyMember || !team.invitations.add(id)) {
        skipped.add(id);
      } else {
        sent++;
      }
    }
    return {
      'data': {'sent': sent, 'skipped': skipped},
    };
  }

  @override
  Future<Map<String, dynamic>> startQuest(String teamId, String questId) async {
    await _wait();
    final team = _requireLeader(teamId);
    final quest = _quests[questId];
    if (quest == null) {
      throw const AppException(
        code: ErrorCodes.questNotFound,
        message: 'The requested team quest does not exist.',
        statusCode: 404,
      );
    }
    if (team.activeQuest != null) {
      throw const AppException(
        code: ErrorCodes.questAlreadyActive,
        message: 'This team already has an active quest.',
        statusCode: 409,
      );
    }
    if (team.completedQuestIds.contains(questId)) {
      throw const AppException(
        code: ErrorCodes.questAlreadyCompleted,
        message: 'This team has already completed this quest.',
        statusCode: 409,
      );
    }
    team.activeQuest = _teamQuest(quest, team.id, team.name);
    team.addActivity(
      TeamActivityType.questStarted,
      '${team.name} started ${quest.titleEn}.',
      'بدأ فريق ${team.name} مهمة ${quest.titleAr}.',
    );
    return {'data': _teamQuestJson(team.activeQuest!)};
  }

  @override
  Future<Map<String, dynamic>> getActiveQuest(String teamId) async {
    await _wait();
    final team = _teams[teamId];
    if (team == null) _notFound();
    if (team!.activeQuest == null) {
      throw const AppException(
        code: ErrorCodes.noActiveQuest,
        message: 'This team has no active quest.',
        statusCode: 404,
      );
    }
    return {'data': _teamQuestJson(team.activeQuest!)};
  }

  @override
  Future<Map<String, dynamic>> simulateCompleteQuest(String teamId) async {
    await _wait();
    final team = _requireLeader(teamId);
    if (!simulationEnabled) {
      throw const AppException(
        code: ErrorCodes.simulationDisabled,
        message: 'Quest simulation is disabled.',
        statusCode: 403,
      );
    }
    final quest = team.activeQuest;
    if (quest == null) {
      throw const AppException(
        code: ErrorCodes.noActiveQuest,
        message: 'This team has no active quest.',
        statusCode: 404,
      );
    }
    final completed = quest.copyWithProgress(quest.totalSteps);
    team.questsCompleted += 1;
    team
      ..completedQuestIds.add(quest.id)
      ..completedQuests[quest.id] = completed
      ..teamXp += quest.rewardXp
      ..activeQuest = null
      ..addActivity(
        TeamActivityType.questCompleted,
        '${team.name} completed ${quest.titleEn}.',
        'أكمل فريق ${team.name} مهمة ${quest.titleAr}.',
      );
    return {
      'data': {
        'team': team.toDetailJson(),
        'reward': {
          'team_xp': team.teamXp,
          'badge_en': completed.badgeEn,
          'badge_ar': completed.badgeAr,
        },
      },
    };
  }

  _TeamRecord _requireLeader(String teamId) {
    final team = _teams[teamId];
    if (team == null) _notFound();
    if (team!.myRole != TeamRole.leader) {
      throw const AppException(
        code: ErrorCodes.notTeamLeader,
        message: 'Only the team leader can perform this action.',
        statusCode: 403,
      );
    }
    return team;
  }

  static void _notFound() {
    throw const AppException(
      code: ErrorCodes.teamNotFound,
      message: 'The requested team does not exist.',
      statusCode: 404,
    );
  }

  static void _validatePage(int page, int limit) {
    if (page < 1 || limit < 1 || limit > 50) {
      throw const AppException(
        code: ErrorCodes.validation,
        message: 'Invalid page or page size.',
        statusCode: 422,
        details: {'page': 'INVALID'},
      );
    }
  }

  static Map<String, dynamic> _page(
    List<Map<String, dynamic>> items,
    int page,
    int limit,
  ) {
    final start = (page - 1) * limit;
    final data = start >= items.length
        ? <Map<String, dynamic>>[]
        : items.skip(start).take(limit).toList();
    return {
      'data': data,
      'meta': {
        'page': page,
        'limit': limit,
        'total': items.length,
        'total_pages': items.isEmpty ? 1 : (items.length / limit).ceil(),
      },
    };
  }

  static TeamMember _member(
    String id,
    String name, [
    TeamRole role = TeamRole.member,
  ]) => TeamMember(userId: id, name: name, avatar: null, role: role);

  static TeamActivity _activity(
    String id,
    TeamActivityType type,
    String en,
    String ar,
  ) => TeamActivity(
    id: id,
    type: type,
    messageEn: en,
    messageAr: ar,
    createdAt: DateTime.utc(2026, 12, 1),
  );

  static TeamQuest _teamQuest(Quest quest, String teamId, String teamName) =>
      TeamQuest(
        id: quest.id,
        icon: quest.icon,
        titleEn: quest.titleEn,
        titleAr: quest.titleAr,
        descriptionEn: quest.descriptionEn,
        descriptionAr: quest.descriptionAr,
        rewardXp: quest.rewardXp,
        badgeEn: quest.badgeEn,
        badgeAr: quest.badgeAr,
        steps: [
          for (final step in quest.steps)
            QuestStep(
              id: step.id,
              titleEn: step.titleEn,
              titleAr: step.titleAr,
              status: TeamQuestStepStatus.notStarted,
            ),
        ],
        teamId: teamId,
        teamName: teamName,
        status: TeamQuestStatus.active,
        completedSteps: 0,
        totalSteps: quest.steps.length,
        simulationOnly: true,
      );

  static Map<String, dynamic> _questJson(Quest quest) => {
    'id': quest.id,
    'icon': quest.icon,
    'title_en': quest.titleEn,
    'title_ar': quest.titleAr,
    'description_en': quest.descriptionEn,
    'description_ar': quest.descriptionAr,
    'reward_xp': quest.rewardXp,
    'badge_en': quest.badgeEn,
    'badge_ar': quest.badgeAr,
    'steps': [
      for (final step in quest.steps)
        {'id': step.id, 'title_en': step.titleEn, 'title_ar': step.titleAr},
    ],
  };

  static Map<String, dynamic> _teamQuestJson(TeamQuest quest) => {
    ..._questJson(quest),
    'team_id': quest.teamId,
    'team_name': quest.teamName,
    'status': quest.status.wire,
    'completed_steps': quest.completedSteps,
    'total_steps': quest.totalSteps,
    'simulation_only': quest.simulationOnly,
    'steps': [
      for (final step in quest.steps)
        {
          'id': step.id,
          'title_en': step.titleEn,
          'title_ar': step.titleAr,
          'status': step.status?.wire ?? TeamQuestStepStatus.notStarted.wire,
        },
    ],
  };
}

class _TeamRecord {
  _TeamRecord({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.visibility,
    required this.isSample,
    required this.members,
    this.myRole,
    this.isMember = false,
    this.teamXp = 0,
    this.questsCompleted = 0,
    this.activeQuest,
    required this.activity,
  });

  final String id;
  final String name;
  final String? description;
  final TeamIcon icon;
  final TeamVisibility visibility;
  final bool isSample;
  final List<TeamMember> members;
  final List<TeamActivity> activity;
  final Set<String> completedQuestIds = {};
  final Map<String, TeamQuest> completedQuests = {};
  final Set<String> invitations = {};
  TeamRole? myRole;
  bool isMember;
  int teamXp;
  int questsCompleted;
  TeamQuest? activeQuest;
  int _activityId = 0;

  void addActivity(TeamActivityType type, String en, String ar) {
    _activityId++;
    activity.insert(
      0,
      TeamMockDataSource._activity('${id}_activity_$_activityId', type, en, ar),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'icon': icon.wire,
    'visibility': visibility.wire,
    'member_count': members.length,
    'team_xp': teamXp,
    'quests_completed': questsCompleted,
    'is_sample': isSample,
    'is_member': isMember,
    'active_quest': activeQuest == null
        ? null
        : {
            'quest_id': activeQuest!.id,
            'title_en': activeQuest!.titleEn,
            'title_ar': activeQuest!.titleAr,
            'completed_steps': activeQuest!.completedSteps,
            'total_steps': activeQuest!.totalSteps,
          },
  };

  Map<String, dynamic> toDetailJson() => {
    ...toJson(),
    'my_role': myRole?.wire,
    'members': [
      for (final member in members)
        {
          'user_id': member.userId,
          'name': member.name,
          'avatar': member.avatar,
          'role': member.role.wire,
        },
    ],
    'activity': [
      for (final entry in activity)
        {
          'id': entry.id,
          'type': entry.type.wire,
          'message_en': entry.messageEn,
          'message_ar': entry.messageAr,
          'created_at': entry.createdAt.toIso8601String(),
        },
    ],
  };
}

extension on TeamQuest {
  TeamQuest copyWithProgress(int completed) => TeamQuest(
    id: id,
    icon: icon,
    titleEn: titleEn,
    titleAr: titleAr,
    descriptionEn: descriptionEn,
    descriptionAr: descriptionAr,
    rewardXp: rewardXp,
    badgeEn: badgeEn,
    badgeAr: badgeAr,
    steps: [
      for (final (index, step) in steps.indexed)
        QuestStep(
          id: step.id,
          titleEn: step.titleEn,
          titleAr: step.titleAr,
          status: index < completed
              ? TeamQuestStepStatus.completed
              : TeamQuestStepStatus.notStarted,
        ),
    ],
    teamId: teamId,
    teamName: teamName,
    status: completed == totalSteps
        ? TeamQuestStatus.completed
        : TeamQuestStatus.active,
    completedSteps: completed,
    totalSteps: totalSteps,
    simulationOnly: simulationOnly,
  );
}
