import 'dart:async';
import 'dart:typed_data';

import 'package:aswani/core/config/app_settings.dart';
import 'package:aswani/core/errors/failure.dart';
import 'package:aswani/core/network/upload.dart';
import 'package:aswani/core/result/result.dart';
import 'package:aswani/core/router/app_router.dart';
import 'package:aswani/core/session/session_controller.dart';
import 'package:aswani/features/travel_diary/data/datasources/travel_diary_mock_datasource.dart';
import 'package:aswani/features/travel_diary/data/datasources/travel_diary_remote_datasource.dart';
import 'package:aswani/features/travel_diary/data/repositories/travel_diary_repository_impl.dart';
import 'package:aswani/features/travel_diary/domain/entities/memory.dart';
import 'package:aswani/features/travel_diary/presentation/screens/memory_form_screen.dart';
import 'package:aswani/features/travel_diary/presentation/screens/memory_screen.dart';
import 'package:aswani/features/travel_diary/presentation/screens/travel_diary_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/pump_app.dart';

T _ok<T>(Result<T> r) => (r as Success<T>).value;
Failure _fail<T>(Result<T> r) => (r as Error<T>).failure;

final _today = DateTime(2026, 12, 4);
UploadFile _photo(String name) =>
    UploadFile(name: name, bytes: Uint8List(8), path: '/tmp/$name');

MemoryDraft _draft({
  String title = 'Sunset by the river',
  String story = '',
  String place = 'The Nile, Aswan',
  DateTime? day,
  List<UploadFile> photos = const [],
  List<String> keep = const [],
  Set<MemoryTag> tags = const {},
}) => MemoryDraft(
  title: title,
  story: story,
  placeName: place,
  visitedOn: day ?? DateTime(2026, 12, 1),
  newPhotos: photos,
  keepPhotos: keep,
  tags: tags,
);

Future<(ProviderContainer, GoRouter)> _signedIn(WidgetTester tester) async {
  final container = await pumpApp(tester);
  container
      .read(sessionProvider.notifier)
      .signedIn(
        const Session(
          userId: 'u_1',
          displayName: 'Laila Hassan',
          hasPreferences: true,
        ),
      );
  await tester.pumpAndSettle();
  final router = container.read(appRouterProvider)..go('/home');
  await tester.pumpAndSettle();
  return (container, router);
}

Future<void> _scrollIn<T>(
  WidgetTester tester,
  Finder f, {
  double delta = 200,
}) async {
  await tester.scrollUntilVisible(
    f,
    delta,
    scrollable: find
        .descendant(of: find.byType(T), matching: find.byType(Scrollable))
        .first,
  );
  await tester.pumpAndSettle();
}

/// Types like a user: enter the text, then close the keyboard (a focused
/// field would pull the list back to itself).
Future<void> _type(WidgetTester tester, Finder field, String text) async {
  await tester.enterText(field, text);
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

Finder _field(String hint) =>
    find.ancestor(of: find.text(hint), matching: find.byType(TextField));

void main() {
  group('rules', () {
    test('a good draft passes', () {
      expect(MemoryRules.check(_draft(), today: _today), isEmpty);
    });

    test('title, place, date, story and photos', () {
      expect(MemoryRules.check(_draft(title: '  '), today: _today), {
        'title': 'REQUIRED',
      });
      expect(MemoryRules.check(_draft(title: 'Hi'), today: _today), {
        'title': 'TOO_SHORT',
      });
      expect(MemoryRules.check(_draft(title: 'a' * 81), today: _today), {
        'title': 'TOO_LONG',
      });
      expect(MemoryRules.check(_draft(place: ''), today: _today), {
        'place_name': 'REQUIRED',
      });
      expect(
        MemoryRules.check(_draft(day: DateTime(2026, 12, 5)), today: _today),
        {'visited_on': 'IN_FUTURE'},
      );
      expect(
        MemoryRules.check(_draft(day: DateTime(2026, 12, 4)), today: _today),
        isEmpty,
        reason: 'today is fine',
      );
      expect(
        MemoryRules.check(_draft(day: DateTime(1999, 12, 31)), today: _today),
        {'visited_on': 'TOO_EARLY'},
      );
      expect(MemoryRules.check(_draft(story: 'a' * 2001), today: _today), {
        'story': 'TOO_LONG',
      });
      expect(
        MemoryRules.check(
          _draft(
            photos: [for (var i = 0; i < 3; i++) _photo('$i.jpg')],
            keep: [for (var i = 0; i < 6; i++) 'https://x/$i.jpg'],
          ),
          today: _today,
        ),
        {'photos': 'TOO_MANY_PHOTOS'},
      );
      expect(
        MemoryRules.check(_draft(photos: [_photo('a.pdf')]), today: _today),
        {'photos': 'UNSUPPORTED_FILE_TYPE'},
      );
    });
  });

  group('mock, as the contract says', () {
    late TravelDiaryRepositoryImpl repo;
    setUp(
      () => repo = TravelDiaryRepositoryImpl(
        TravelDiaryMockDataSource(delay: Duration.zero, now: () => _today),
      ),
    );

    test('three sample memories, newest visit first', () async {
      final s = _ok(await repo.getSummary());
      expect((s.memories, s.places, s.photos), (3, 3, 5));
      final page = _ok(await repo.getMemories());
      expect(page.items.map((m) => m.id), ['m_nile', 'm_colors', 'm_columns']);
      expect(page.items.first.tags, [MemoryTag.nile, MemoryTag.slowMoments]);
    });

    test('create, edit (keep some photos), delete', () async {
      final created = _ok(
        await repo.create(
          _draft(
            day: _today,
            photos: [_photo('a.jpg'), _photo('b.png')],
            tags: {MemoryTag.nile},
          ),
        ),
      );
      expect(created.photos, ['/tmp/a.jpg', '/tmp/b.png']);
      expect(_ok(await repo.getMemories()).items.first.id, created.id);
      expect(_ok(await repo.getSummary()).photos, 7);

      final edited = _ok(
        await repo.update(
          created.id,
          _draft(
            title: 'Sunset, again',
            day: _today,
            keep: ['/tmp/b.png'],
            photos: [_photo('c.webp')],
          ),
        ),
      );
      expect(edited.title, 'Sunset, again');
      expect(edited.photos, ['/tmp/b.png', '/tmp/c.webp']);

      final bad = _fail(
        await repo.update(created.id, _draft(keep: ['https://elsewhere/x'])),
      );
      expect(bad.fieldErrors, {'keep_photos': 'INVALID'});

      expect(await repo.delete(created.id), isA<Success<void>>());
      expect(
        _fail(await repo.getMemory(created.id)).code,
        ErrorCodes.memoryNotFound,
      );
    });

    test('the server refuses what the form refuses', () async {
      final r = _fail(
        await repo.create(_draft(title: 'x', day: DateTime(2027))),
      );
      expect(r.code, ErrorCodes.validation);
      expect(r.fieldErrors, {'title': 'TOO_SHORT', 'visited_on': 'IN_FUTURE'});
    });

    test('pages of 20', () async {
      for (var i = 0; i < 20; i++) {
        _ok(await repo.create(_draft(title: 'Memory $i')));
      }
      final first = _ok(await repo.getMemories());
      expect((first.items.length, first.hasMore), (20, true));
      final second = _ok(await repo.getMemories(page: 2));
      expect((second.items.length, second.hasMore), (3, false));
    });
  });

  test('remote follows the contract: paths, bodies and shapes', () async {
    final json = {
      'id': 'm1',
      'title': 'When the Nile slowed time',
      'story': 'Gold light.',
      'place_name': 'The Nile, Aswan',
      'visited_on': '2026-05-18',
      'tags': ['nile', 'unknown_tag'],
      'photos': ['https://cdn.test/1.jpg'],
      'is_private': true,
      'created_at': '2026-05-18T10:00:00Z',
    };
    final api = FakeApi((r) {
      return switch ((r.method, r.path)) {
        ('GET', '/diary/summary') => reply(200, {
          'data': {'memories': 1, 'places': 1, 'photos': 1},
        }),
        ('GET', '/diary/memories') => reply(200, {
          'data': [json],
          'meta': {'page': 1, 'limit': 20, 'total': 1, 'total_pages': 1},
        }),
        ('POST', '/diary/memories') => reply(201, {'data': json}),
        ('PATCH', '/diary/memories/m1') => reply(200, {'data': json}),
        ('DELETE', '/diary/memories/m1') => reply(204),
        _ => reply(404, apiError('MEMORY_NOT_FOUND')),
      };
    });
    final repo = TravelDiaryRepositoryImpl(
      TravelDiaryRemoteDataSource(api.client()),
    );
    expect(_ok(await repo.getSummary()).photos, 1);
    final page = _ok(await repo.getMemories());
    expect(api.requests.last.queryParameters, {'page': 1, 'limit': 20});
    final m = page.items.single;
    expect(m.visitedOn, DateTime(2026, 5, 18));
    expect(m.tags, [MemoryTag.nile], reason: 'unknown tags are skipped');

    _ok(
      await repo.create(
        _draft(
          story: '  Gold light.  ',
          photos: [_photo('a.jpg')],
          tags: {MemoryTag.nile, MemoryTag.history},
        ),
      ),
    );
    final form = api.requests.last.data as FormData;
    final fields = [for (final f in form.fields) '${f.key}=${f.value}'];
    expect(fields, [
      'title=Sunset by the river',
      'story=Gold light.',
      'place_name=The Nile, Aswan',
      'visited_on=2026-12-01',
      'tags=nile',
      'tags=history',
    ]);
    expect(form.files.single.key, 'photos');

    _ok(await repo.update('m1', _draft(keep: ['https://cdn.test/1.jpg'])));
    final patch = api.requests.last.data as FormData;
    expect(api.requests.last.method, 'PATCH');
    expect(
      patch.fields.where((f) => f.key == 'keep_photos').map((f) => f.value),
      ['https://cdn.test/1.jpg'],
    );
    expect(await repo.delete('m1'), isA<Success<void>>());
    expect(_fail(await repo.getMemory('gone')).code, ErrorCodes.memoryNotFound);
  });

  testWidgets('"+" > Travel Diary: write a memory, see it, delete it', (
    tester,
  ) async {
    final (_, router) = await _signedIn(tester);
    await tester.tap(find.bySemanticsLabel('Open discoveries'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Travel Diary'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/diary');
    expect(find.byType(TravelDiaryScreen), findsOneWidget);
    expect(find.text("Laila's personal journal"), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Memories: 3')), findsOneWidget);

    await _scrollIn<TravelDiaryScreen>(tester, find.text('Create New Memory'));
    await tester.tap(find.text('Create New Memory'));
    await tester.pumpAndSettle();
    expect(find.byType(MemoryFormScreen), findsOneWidget);

    // Empty: every required field says so.
    await _scrollIn<MemoryFormScreen>(tester, find.text('Save memory'));
    await tester.tap(find.text('Save memory'));
    await tester.pumpAndSettle();
    expect(find.text('This is required.'), findsNWidgets(3));

    await _scrollIn<MemoryFormScreen>(
      tester,
      _field('What will you remember about today?'),
      delta: -200,
    );
    await _type(tester, _field('What will you remember about today?'), 'Hi');
    await _scrollIn<MemoryFormScreen>(tester, find.text('Save memory'));
    await tester.tap(find.text('Save memory'));
    await tester.pumpAndSettle();
    await _scrollIn<MemoryFormScreen>(
      tester,
      find.text('Use at least 3 characters.'),
      delta: -200,
    );
    expect(find.text('Use at least 3 characters.'), findsOneWidget);

    await _type(
      tester,
      find.widgetWithText(TextField, 'Hi'),
      'Tea by the river',
    );
    await tester.enterText(_field('Choose a place or write its name'), 'phil');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Philae Temple').last);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await _scrollIn<MemoryFormScreen>(tester, find.text('Choose the day'));
    await tester.tap(find.text('Choose the day'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await _scrollIn<MemoryFormScreen>(tester, find.text('Nile'));
    await tester.tap(find.text('Nile'));
    await _scrollIn<MemoryFormScreen>(tester, find.text('Save memory'));
    await tester.tap(find.text('Save memory'));
    await tester.pumpAndSettle();

    expect(find.byType(MemoryScreen), findsOneWidget);
    expect(find.text('Tea by the river'), findsOneWidget);
    expect(find.text('Philae Temple'), findsOneWidget);
    expect(find.text('Memory saved'), findsOneWidget);

    // Delete, after confirming.
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete this memory?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Memory deleted'), findsOneWidget);
    expect(router.state.matchedLocation, '/diary');
    expect(find.text('Tea by the river'), findsNothing);
  });

  testWidgets('edit keeps the rest; leaving with changes asks first', (
    tester,
  ) async {
    final (_, router) = await _signedIn(tester);
    unawaited(router.push('/diary/m_colors'));
    await tester.pumpAndSettle();
    expect(find.text('Colors to remember'), findsOneWidget);
    await _scrollIn<MemoryScreen>(tester, find.text('Edit'));
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Edit memory'), findsOneWidget);

    final title = find.widgetWithText(TextField, 'Colors to remember');
    await _type(tester, title, 'Colors I keep');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Discard this memory?'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await _scrollIn<MemoryFormScreen>(tester, find.text('Save changes'));
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, '/diary/m_colors');
    await _scrollIn<MemoryScreen>(
      tester,
      find.text('Colors I keep'),
      delta: -200,
    );
    expect(find.text('Colors I keep'), findsOneWidget);
    expect(find.text('Nubian Village, Aswan'), findsOneWidget);
  });

  testWidgets('photo album shows every photo', (tester) async {
    final (_, router) = await _signedIn(tester);
    unawaited(router.push('/diary'));
    await tester.pumpAndSettle();
    await _scrollIn<TravelDiaryScreen>(tester, find.text('Photo album'));
    await tester.tap(find.text('Photo album'));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel('When the Nile slowed time'),
      findsNWidgets(2),
    );
    expect(find.bySemanticsLabel('A morning among columns'), findsOneWidget);
  });

  testWidgets('Arabic: right to left, Arabic letters', (tester) async {
    final (container, router) = await _signedIn(tester);
    container.read(localeProvider.notifier).setLocale(LocaleController.arabic);
    unawaited(router.push('/diary/new'));
    await tester.pumpAndSettle();
    expect(find.text('ذكرى جديدة'), findsOneWidget);
    expect(find.text('عنوان الذكرى *'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(MemoryFormScreen))),
      TextDirection.rtl,
    );
  });
}
