import '../../../../core/assets/app_images.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/network/upload.dart';
import '../../../../core/pagination/paged.dart';
import '../../domain/entities/memory.dart';
import '../models/memory_dto.dart';
import 'travel_diary_datasource.dart';

/// In-memory diary that follows contract v0.4 and its rules (the same
/// limits as `MemoryRules`), with the three sample memories of the design.
/// New photos keep their local path, so they show right away.
class TravelDiaryMockDataSource implements TravelDiaryDataSource {
  TravelDiaryMockDataSource({
    this.delay = const Duration(milliseconds: 400),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    final year = _now().year;
    _items.addAll([
      _seed(
        'm_nile',
        'When the Nile slowed time',
        'We sailed until the light turned gold. Nobody spoke for a while.',
        'The Nile, Aswan',
        DateTime(year, 5, 18),
        ['nile', 'slow_moments'],
        [AppImages.homeHero, AppImages.onboardingNile],
      ),
      _seed(
        'm_colors',
        'Colors to remember',
        'I paused at every doorway; every color had a story. A day full of '
            'welcome and small details.',
        'Nubian Village, Aswan',
        DateTime(year, 5, 17),
        ['culture'],
        [AppImages.nubianVillage, AppImages.homeStory],
      ),
      _seed(
        'm_columns',
        'A morning among columns',
        'Early light on the columns, and the river all around the island.',
        'Philae Temple',
        DateTime(year, 5, 16),
        ['history'],
        [AppImages.philaeTemple],
      ),
    ]);
  }

  final Duration delay;
  final DateTime Function() _now;
  final List<Map<String, dynamic>> _items = [];
  int _nextId = 1;

  Future<void> _wait() => Future<void>.delayed(delay);

  Map<String, dynamic> _seed(
    String id,
    String title,
    String story,
    String place,
    DateTime day,
    List<String> tags,
    List<String> photos,
  ) => {
    'id': id,
    'title': title,
    'story': story,
    'place_name': place,
    'visited_on': MemoryDto.dayString(day),
    'tags': tags,
    'photos': photos,
    'is_private': true,
    'created_at': day.toUtc().toIso8601String(),
  };

  void _sort() => _items.sort((a, b) {
    final byDay = (b['visited_on'] as String).compareTo(
      a['visited_on'] as String,
    );
    return byDay != 0
        ? byDay
        : (b['created_at'] as String).compareTo(a['created_at'] as String);
  });

  Map<String, dynamic> _find(String id) {
    final m = _items.where((m) => m['id'] == id).firstOrNull;
    if (m == null) {
      throw const AppException(
        code: ErrorCodes.memoryNotFound,
        message: 'Memory not found',
        statusCode: 404,
      );
    }
    return m;
  }

  /// Runs the contract's checks on the form, as the server would.
  void _validate(
    Map<String, Object?> f,
    List<UploadFile> photos, {
    List<String> kept = const [],
  }) {
    final day = DateTime.tryParse(f['visited_on'] as String? ?? '');
    final errors = MemoryRules.check(
      MemoryDraft(
        title: f['title'] as String? ?? '',
        story: f['story'] as String? ?? '',
        placeName: f['place_name'] as String? ?? '',
        visitedOn: day,
        newPhotos: photos,
        keepPhotos: kept,
      ),
      today: _now(),
    );
    final tags = (f['tags'] as List<Object?>? ?? const []);
    if (tags.any((t) => MemoryTag.fromWire(t as String?) == null)) {
      errors['tags'] = 'INVALID';
    }
    if (errors.isNotEmpty) {
      throw AppException(
        code: ErrorCodes.validation,
        message: 'Invalid memory',
        statusCode: 422,
        details: errors,
      );
    }
  }

  @override
  Future<Map<String, dynamic>> getSummary() async {
    await _wait();
    return {
      'memories': _items.length,
      'places': {
        for (final m in _items) (m['place_name'] as String).toLowerCase(),
      }.length,
      'photos': _items.fold(0, (n, m) => n + (m['photos'] as List).length),
    };
  }

  @override
  Future<Paged<Map<String, dynamic>>> getMemories({int page = 1}) async {
    await _wait();
    _sort();
    final start = (page - 1) * kPageSize;
    final items = start >= _items.length
        ? <Map<String, dynamic>>[]
        : _items.skip(start).take(kPageSize).toList();
    return Paged(
      items: [for (final m in items) Map.of(m)],
      page: page,
      totalPages: (_items.length / kPageSize).ceil().clamp(1, 1 << 20),
      total: _items.length,
    );
  }

  @override
  Future<Map<String, dynamic>> getMemory(String id) async {
    await _wait();
    return Map.of(_find(id));
  }

  @override
  Future<Map<String, dynamic>> create(
    Map<String, Object?> fields,
    List<UploadFile> photos,
  ) async {
    await _wait();
    _validate(fields, photos);
    final now = _now();
    final memory = {
      'id': 'm_new_${_nextId++}',
      'title': (fields['title'] as String).trim(),
      'story': (fields['story'] as String? ?? '').trim(),
      'place_name': (fields['place_name'] as String).trim(),
      'visited_on': fields['visited_on'],
      'tags': [...?fields['tags'] as List<Object?>?],
      'photos': [for (final p in photos) p.path],
      'is_private': true,
      'created_at': now.toUtc().toIso8601String(),
    };
    _items.add(memory);
    return Map.of(memory);
  }

  @override
  Future<Map<String, dynamic>> update(
    String id,
    Map<String, Object?> fields,
    List<UploadFile> photos,
  ) async {
    await _wait();
    final memory = _find(id);
    final old = (memory['photos'] as List).cast<String>();
    final kept = [
      for (final k in fields['keep_photos'] as List<Object?>? ?? const [])
        k as String,
    ];
    if (kept.any((k) => !old.contains(k))) {
      throw const AppException(
        code: ErrorCodes.validation,
        message: 'Unknown photo',
        statusCode: 422,
        details: {'keep_photos': 'INVALID'},
      );
    }
    _validate(fields, photos, kept: kept);
    memory
      ..['title'] = (fields['title'] as String).trim()
      ..['story'] = (fields['story'] as String? ?? '').trim()
      ..['place_name'] = (fields['place_name'] as String).trim()
      ..['visited_on'] = fields['visited_on']
      ..['tags'] = [...?fields['tags'] as List<Object?>?]
      ..['photos'] = [...kept, for (final p in photos) p.path];
    return Map.of(memory);
  }

  @override
  Future<void> delete(String id) async {
    await _wait();
    _items.remove(_find(id));
  }
}
