import 'dart:async';

import 'package:aswani/core/errors/app_exception.dart';
import 'package:aswani/core/router/app_router.dart';
import 'package:aswani/core/session/session_controller.dart';
import 'package:aswani/features/team_exploration/data/datasources/team_mock_datasource.dart';
import 'package:aswani/features/team_exploration/domain/entities/team.dart';
import 'package:aswani/features/team_exploration/team_exploration_providers.dart';
import 'package:aswani/features/team_exploration/team_routes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  group('TeamMockDataSource', () {
    test('serves quests and paginated public sample teams', () async {
      final source = TeamMockDataSource(delay: Duration.zero);

      final quests = (await source.getQuests())['data'] as List<dynamic>;
      expect(quests, hasLength(4));
      expect(
        (quests.first as Map<String, dynamic>)['title_en'],
        'Three footsteps into history',
      );
      expect((quests.first as Map<String, dynamic>)['reward_xp'], 300);
      expect((await source.getMyTeams())['data'], isEmpty);

      final page = await source.getTeams(page: 1, limit: 1);
      expect((page['data'] as List<dynamic>), hasLength(1));
      expect(page['meta'], {
        'page': 1,
        'limit': 1,
        'total': 2,
        'total_pages': 2,
      });
      final filtered = await source.getTeams(
        query: 'nubian',
        page: 1,
        limit: 20,
      );
      expect(
        ((filtered['data'] as List<dynamic>).single
            as Map<String, dynamic>)['id'],
        't_nubia',
      );
    });

    test(
      'creates a leader team, invites, starts and completes a quest once',
      () async {
        final source = TeamMockDataSource(
          delay: Duration.zero,
          userId: 'u_test',
          userName: 'Test Explorer',
        );
        final created =
            (await source.createTeam(
                  name: 'Nile Friends',
                  description: 'Shared discoveries',
                  icon: TeamIcon.compass.wire,
                  visibility: TeamVisibility.private.wire,
                ))['data']
                as Map<String, dynamic>;
        final teamId = created['id'] as String;
        expect(created['my_role'], 'leader');
        expect(created['member_count'], 1);
        expect(created['is_member'], isTrue);
        expect(created['description'], 'Shared discoveries');

        final candidates = await source.getInviteCandidates(
          teamId,
          page: 1,
          limit: 20,
        );
        expect((candidates['data'] as List<dynamic>), hasLength(4));
        final invitations =
            (await source.sendInvitations(teamId, [
                  'u_omar',
                  'u_unknown',
                  'u_omar',
                ]))['data']
                as Map<String, dynamic>;
        expect(invitations['sent'], 1);
        expect(invitations['skipped'], ['u_unknown', 'u_omar']);

        await expectLater(
          source.startQuest(teamId, 'unknown'),
          throwsA(
            isA<AppException>().having(
              (error) => error.code,
              'code',
              'QUEST_NOT_FOUND',
            ),
          ),
        );
        final started =
            (await source.startQuest(teamId, 'q_gems'))['data']
                as Map<String, dynamic>;
        expect(started['status'], 'active');
        expect(started['total_steps'], 3);
        expect(
          ((started['steps'] as List<dynamic>).first
              as Map<String, dynamic>)['status'],
          'not_started',
        );
        await expectLater(
          source.startQuest(teamId, 'q_nile'),
          throwsA(
            isA<AppException>().having(
              (error) => error.code,
              'code',
              'QUEST_ALREADY_ACTIVE',
            ),
          ),
        );
        expect(
          (await source.getActiveQuest(teamId))['data'],
          isA<Map<String, dynamic>>(),
        );

        final completed =
            (await source.simulateCompleteQuest(teamId))['data']
                as Map<String, dynamic>;
        final resultTeam = completed['team'] as Map<String, dynamic>;
        final reward = completed['reward'] as Map<String, dynamic>;
        expect(resultTeam['team_xp'], 300);
        expect(resultTeam['quests_completed'], 1);
        expect(resultTeam['active_quest'], isNull);
        expect(reward['team_xp'], 300);
        expect(reward['badge_en'], 'Co-op Exploration badge');
        expect(
          (resultTeam['activity'] as List<dynamic>).first,
          isA<Map<String, dynamic>>(),
        );

        await expectLater(
          source.getActiveQuest(teamId),
          throwsA(
            isA<AppException>().having(
              (error) => error.code,
              'code',
              'NO_ACTIVE_QUEST',
            ),
          ),
        );
        await expectLater(
          source.startQuest(teamId, 'q_gems'),
          throwsA(
            isA<AppException>().having(
              (error) => error.code,
              'code',
              'QUEST_ALREADY_COMPLETED',
            ),
          ),
        );
        final myTeams = (await source.getMyTeams())['data'] as List<dynamic>;
        expect((myTeams.single as Map<String, dynamic>)['team_xp'], 300);
      },
    );

    test(
      'joins public teams and enforces leader, input, and simulation rules',
      () async {
        final source = TeamMockDataSource(delay: Duration.zero);
        final joined =
            (await source.joinTeam('t_nile'))['data'] as Map<String, dynamic>;
        expect(joined['is_member'], isTrue);
        expect(joined['member_count'], 5);
        expect(joined['my_role'], 'member');
        expect((await source.getMyTeams())['data'], hasLength(1));
        await expectLater(
          source.joinTeam('t_nile'),
          throwsA(
            isA<AppException>().having(
              (error) => error.code,
              'code',
              'ALREADY_MEMBER',
            ),
          ),
        );
        await expectLater(
          source.getInviteCandidates('t_nile', page: 1, limit: 20),
          throwsA(
            isA<AppException>().having(
              (error) => error.code,
              'code',
              'NOT_TEAM_LEADER',
            ),
          ),
        );
        await expectLater(
          source.createTeam(
            name: 'x',
            icon: TeamIcon.compass.wire,
            visibility: TeamVisibility.public.wire,
          ),
          throwsA(
            isA<AppException>().having(
              (error) => error.code,
              'code',
              'VALIDATION_ERROR',
            ),
          ),
        );
        await expectLater(
          source.getTeam('missing'),
          throwsA(
            isA<AppException>().having(
              (error) => error.code,
              'code',
              'TEAM_NOT_FOUND',
            ),
          ),
        );

        final disabled = TeamMockDataSource(
          delay: Duration.zero,
          simulationEnabled: false,
        );
        final disabledTeam =
            (await disabled.createTeam(
                  name: 'Team Delta',
                  icon: TeamIcon.compass.wire,
                  visibility: TeamVisibility.public.wire,
                ))['data']
                as Map<String, dynamic>;
        final disabledTeamId = disabledTeam['id'] as String;
        await disabled.startQuest(disabledTeamId, 'q_nile');
        await expectLater(
          disabled.simulateCompleteQuest(disabledTeamId),
          throwsA(
            isA<AppException>().having(
              (error) => error.code,
              'code',
              'SIMULATION_DISABLED',
            ),
          ),
        );
      },
    );
  });

  testWidgets('Team discovery opens the hub and supports create and find', (
    tester,
  ) async {
    final container = await pumpApp(
      tester,
      overrides: [
        teamDataSourceProvider.overrideWithValue(
          TeamMockDataSource(delay: Duration.zero),
        ),
      ],
    );
    container
        .read(sessionProvider.notifier)
        .signedIn(
          const Session(
            userId: 'u_test',
            displayName: 'Test Explorer',
            hasPreferences: true,
          ),
        );
    await tester.pumpAndSettle();
    final router = container.read(appRouterProvider);

    await tester.tap(find.bySemanticsLabel('Open discoveries'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Team Exploration'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, TeamRoutes.hub);
    expect(find.text('Better stories. Together.'), findsOneWidget);
    expect(find.text('Three footsteps into history'), findsOneWidget);
    expect(find.bySemanticsLabel('Open discoveries'), findsOneWidget);

    router.go(TeamRoutes.find);
    await tester.pumpAndSettle();
    expect(find.text('Find your kind of explorers.'), findsOneWidget);
    expect(find.text('Nile Friends'), findsOneWidget);
    expect(find.text('Nubian Explorers'), findsOneWidget);

    router.go(TeamRoutes.create);
    await tester.pumpAndSettle();
    expect(find.text('A team that feels like you.'), findsOneWidget);
    expect(
      find.textContaining('Private teams do not appear in public listings.'),
      findsOneWidget,
    );
    final name = find.byKey(const Key('team.name'));
    await tester.enterText(name, 'River Circle');
    expect(tester.widget<TextFormField>(name).controller!.text, 'River Circle');
    await tester.pump();
    final createButton = find.widgetWithText(FilledButton, 'Create team');
    expect(tester.widget<FilledButton>(createButton).onPressed, isNotNull);
    await tester.ensureVisible(find.text('Create team'));
    await tester.tap(createButton);
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, TeamRoutes.detail('t_created_3'));
    expect(find.text('Team Exploration'), findsOneWidget);
  });

  testWidgets('public team details can be joined and refresh membership', (
    tester,
  ) async {
    final container = await pumpApp(
      tester,
      overrides: [
        teamDataSourceProvider.overrideWithValue(
          TeamMockDataSource(delay: Duration.zero),
        ),
      ],
    );
    container
        .read(sessionProvider.notifier)
        .signedIn(
          const Session(
            userId: 'u_test',
            displayName: 'Test Explorer',
            hasPreferences: true,
          ),
        );
    await tester.pumpAndSettle();
    final router = container.read(appRouterProvider)
      ..go(TeamRoutes.detail('t_nubia'));
    await tester.pumpAndSettle();

    expect(find.text('Nubian Explorers'), findsOneWidget);
    expect(find.text('Sample team · Aswan'), findsOneWidget);
    expect(find.text('6 members · Public team'), findsOneWidget);

    await tester.tap(find.text('Join this Team'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, TeamRoutes.detail('t_nubia'));
    expect(find.text('Join this Team'), findsNothing);
    expect(find.text('7 members · Public team'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('A Nubian cultural experience'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('A Nubian cultural experience'), findsOneWidget);
    expect(find.text('Laila Hassan'), findsOneWidget);
  });

  testWidgets(
    'invite screen debounces search, sends selected friends, and pops',
    (tester) async {
      final source = TeamMockDataSource(delay: Duration.zero);
      final created = await tester.runAsync(
        () => source.createTeam(
          name: 'River Circle',
          icon: TeamIcon.compass.wire,
          visibility: TeamVisibility.public.wire,
        ),
      );
      final teamId = (created!['data'] as Map<String, dynamic>)['id'] as String;
      final container = await pumpApp(
        tester,
        overrides: [teamDataSourceProvider.overrideWithValue(source)],
      );
      container
          .read(sessionProvider.notifier)
          .signedIn(
            const Session(
              userId: 'u_laila',
              displayName: 'Laila Hassan',
              hasPreferences: true,
            ),
          );
      await tester.pumpAndSettle();
      final router = container.read(appRouterProvider)
        ..go(TeamRoutes.detail(teamId));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Invite members'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();

      expect(find.text('Every journey starts with company.'), findsOneWidget);
      expect(
        find.text('River Circle · Sample suggested friends'),
        findsOneWidget,
      );
      expect(find.text('Omar Ali'), findsOneWidget);
      expect(find.text('Mariam Hassan'), findsOneWidget);
      expect(find.text('Sara Mahmoud'), findsOneWidget);
      expect(find.text('Ahmed Salem'), findsOneWidget);
      expect(find.text('Send invitations (0)'), findsOneWidget);

      final search = find.byType(TextField);
      await tester.enterText(search, 'Mariam');
      await tester.pump(const Duration(milliseconds: 299));
      expect(find.text('Omar Ali'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();
      expect(find.text('Mariam Hassan'), findsOneWidget);
      expect(find.text('Omar Ali'), findsNothing);

      await tester.tap(find.byTooltip('Add Mariam Hassan'));
      await tester.pump();
      expect(find.text('Send invitations (1)'), findsOneWidget);
      await tester.tap(find.text('Send invitations (1)'));
      await tester.pumpAndSettle();

      expect(router.state.matchedLocation, TeamRoutes.detail(teamId));
      expect(find.text('Sent 1 invitation.'), findsOneWidget);
    },
  );

  testWidgets('invite screen localizes a non-leader permission error', (
    tester,
  ) async {
    final container = await pumpApp(
      tester,
      overrides: [
        teamDataSourceProvider.overrideWithValue(
          TeamMockDataSource(delay: Duration.zero),
        ),
      ],
    );
    container
        .read(sessionProvider.notifier)
        .signedIn(
          const Session(
            userId: 'u_test',
            displayName: 'Test Explorer',
            hasPreferences: true,
          ),
        );
    await tester.pumpAndSettle();
    container.read(appRouterProvider).go(TeamRoutes.invite('t_nile'));
    await tester.pumpAndSettle();

    expect(find.text('Only the team leader can do that.'), findsOneWidget);
    expect(find.text('Choose a team quest'), findsOneWidget);
  });

  testWidgets('team search waits for typing to stop and shows the empty '
      'state', (tester) async {
    final source = _CountingTeams();
    final container = await pumpApp(
      tester,
      overrides: [teamDataSourceProvider.overrideWithValue(source)],
    );
    container
        .read(sessionProvider.notifier)
        .signedIn(
          const Session(
            userId: 'u_test',
            displayName: 'Test Explorer',
            hasPreferences: true,
          ),
        );
    await tester.pumpAndSettle();
    final router = container.read(appRouterProvider)..go('/home');
    await tester.pumpAndSettle();
    unawaited(router.push(TeamRoutes.find));
    await tester.pumpAndSettle();
    final before = source.searches;

    final field = find.byType(TextField);
    for (final text in ['z', 'zz', 'zzz', 'zzzz']) {
      await tester.enterText(field, text);
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(source.searches, before);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(source.searches, before + 1);
    expect(find.text('No public teams found.'), findsOneWidget);
  });

  for (final simulated in [true, false]) {
    testWidgets('the simulation notice follows simulation_only ($simulated)', (
      tester,
    ) async {
      final source = _QuestFlag(simulated);
      final teamId = await tester.runAsync(() async {
        final res = await source.createTeam(
          name: 'River Circle',
          icon: TeamIcon.compass.wire,
          visibility: TeamVisibility.public.wire,
        );
        final id = (res['data'] as Map<String, dynamic>)['id'] as String;
        await source.startQuest(id, 'q_footsteps');
        return id;
      });
      final container = await pumpApp(
        tester,
        overrides: [teamDataSourceProvider.overrideWithValue(source)],
      );
      container
          .read(sessionProvider.notifier)
          .signedIn(
            const Session(
              userId: 'u_laila',
              displayName: 'Laila Hassan',
              hasPreferences: true,
            ),
          );
      await tester.pumpAndSettle();
      final router = container.read(appRouterProvider)..go('/home');
      await tester.pumpAndSettle();
      unawaited(router.push(TeamRoutes.quest(teamId!)));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Simulate completion'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.textContaining('Simulation only'),
        simulated ? findsOneWidget : findsNothing,
      );
    });
  }
}

class _CountingTeams extends TeamMockDataSource {
  _CountingTeams() : super(delay: Duration.zero);

  var searches = 0;

  @override
  Future<Map<String, dynamic>> getTeams({
    String? query,
    required int page,
    required int limit,
  }) {
    searches++;
    return super.getTeams(query: query, page: page, limit: limit);
  }
}

class _QuestFlag extends TeamMockDataSource {
  _QuestFlag(this.simulated) : super(delay: Duration.zero);

  final bool simulated;

  @override
  Future<Map<String, dynamic>> getActiveQuest(String teamId) async {
    final res = await super.getActiveQuest(teamId);
    final quest = res['data'] as Map<String, dynamic>;
    return {
      'data': {...quest, 'simulation_only': simulated},
    };
  }
}
