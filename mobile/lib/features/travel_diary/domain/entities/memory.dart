import '../../../../core/network/upload.dart';

/// The tags a memory can carry.
enum MemoryTag {
  nile('nile'),
  culture('culture'),
  history('history'),
  slowMoments('slow_moments');

  const MemoryTag(this.wire);
  final String wire;

  static MemoryTag? fromWire(String? value) =>
      values.where((t) => t.wire == value).firstOrNull;
}

/// One entry of the travel diary. Memories are private to their author.
class Memory {
  const Memory({
    required this.id,
    required this.title,
    required this.story,
    required this.placeName,
    required this.visitedOn,
    required this.tags,
    required this.photos,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String story;
  final String placeName;

  /// The day of the visit (no time).
  final DateTime visitedOn;
  final List<MemoryTag> tags;

  /// Photo URLs, the cover first.
  final List<String> photos;
  final DateTime createdAt;

  String? get cover => photos.firstOrNull;
}

/// The numbers at the top of the diary.
class DiarySummary {
  const DiarySummary({
    required this.memories,
    required this.places,
    required this.photos,
  });

  final int memories;

  /// Distinct places among the memories.
  final int places;
  final int photos;
}

/// What the New memory / Edit form sends.
class MemoryDraft {
  const MemoryDraft({
    required this.title,
    required this.story,
    required this.placeName,
    required this.visitedOn,
    this.tags = const {},
    this.newPhotos = const [],
    this.keepPhotos = const [],
  });

  final String title;
  final String story;
  final String placeName;
  final DateTime? visitedOn;
  final Set<MemoryTag> tags;
  final List<UploadFile> newPhotos;

  /// When editing: the photo URLs to keep.
  final List<String> keepPhotos;
}

/// The form's limits; the server checks the same.
abstract final class MemoryRules {
  static const int titleMin = 3;
  static const int titleMax = 80;
  static const int storyMax = 2000;
  static const int placeMin = 2;
  static const int placeMax = 80;
  static const int maxPhotos = 8;

  /// Visits before this day are refused (`TOO_EARLY`).
  static final DateTime earliest = DateTime(2000);

  /// Field name (as in the contract) > error code, empty when valid.
  /// [today] is the user's local day.
  static Map<String, String> check(MemoryDraft d, {required DateTime today}) {
    final errors = <String, String>{};
    final title = d.title.trim();
    if (title.isEmpty) {
      errors['title'] = 'REQUIRED';
    } else if (title.length < titleMin) {
      errors['title'] = 'TOO_SHORT';
    } else if (title.length > titleMax) {
      errors['title'] = 'TOO_LONG';
    }
    if (d.story.trim().length > storyMax) errors['story'] = 'TOO_LONG';
    final place = d.placeName.trim();
    if (place.isEmpty) {
      errors['place_name'] = 'REQUIRED';
    } else if (place.length < placeMin) {
      errors['place_name'] = 'TOO_SHORT';
    } else if (place.length > placeMax) {
      errors['place_name'] = 'TOO_LONG';
    }
    final date = d.visitedOn;
    final day = DateTime(today.year, today.month, today.day);
    if (date == null) {
      errors['visited_on'] = 'REQUIRED';
    } else if (DateTime(date.year, date.month, date.day).isAfter(day)) {
      errors['visited_on'] = 'IN_FUTURE';
    } else if (date.isBefore(earliest)) {
      errors['visited_on'] = 'TOO_EARLY';
    }
    if (d.newPhotos.length + d.keepPhotos.length > maxPhotos) {
      errors['photos'] = 'TOO_MANY_PHOTOS';
    } else {
      for (final p in d.newPhotos) {
        final problem = checkUpload(p);
        if (problem != null) {
          errors['photos'] = problem;
          break;
        }
      }
    }
    return errors;
  }
}
