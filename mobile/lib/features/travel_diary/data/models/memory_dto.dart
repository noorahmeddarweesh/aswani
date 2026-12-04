import '../../domain/entities/memory.dart';

/// JSON shapes of contract v0.4, Travel Diary (snake_case), and mapping.
abstract final class MemoryDto {
  static String _s(Map<String, dynamic> j, String key) =>
      j[key] as String? ?? '';

  static DateTime _day(String? v) {
    final d = DateTime.tryParse(v ?? '');
    return d == null ? DateTime(1970) : DateTime(d.year, d.month, d.day);
  }

  static String dayString(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static Memory memory(Map<String, dynamic> j) => Memory(
    id: j['id'] as String,
    title: _s(j, 'title'),
    story: _s(j, 'story'),
    placeName: _s(j, 'place_name'),
    visitedOn: _day(j['visited_on'] as String?),
    tags: [
      for (final t in j['tags'] as List<dynamic>? ?? const [])
        ?MemoryTag.fromWire(t as String?),
    ],
    photos: [
      for (final p in j['photos'] as List<dynamic>? ?? const []) p as String,
    ],
    createdAt:
        DateTime.tryParse(j['created_at'] as String? ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
  );

  static DiarySummary summary(Map<String, dynamic> j) => DiarySummary(
    memories: j['memories'] as int? ?? 0,
    places: j['places'] as int? ?? 0,
    photos: j['photos'] as int? ?? 0,
  );

  /// The form's text fields. `keep_photos` only when editing.
  static Map<String, Object?> fields(MemoryDraft d, {bool editing = false}) => {
    'title': d.title.trim(),
    'story': d.story.trim(),
    'place_name': d.placeName.trim(),
    'visited_on': d.visitedOn == null ? null : dayString(d.visitedOn!),
    'tags': [for (final t in d.tags) t.wire],
    if (editing) 'keep_photos': d.keepPhotos,
  };
}
