import '../../../../core/location/check_in.dart';

String _pick(String lang, String en, String ar) =>
    lang == 'ar' && ar.isNotEmpty ? ar : en;

/// The four collections of the Digital Passport.
enum StampCategory {
  temples('temples'),
  museums('museums'),
  islands('islands'),
  localExperiences('local_experiences'),

  /// A hidden gem's stamp: secret until the gem is discovered.
  hiddenPlaces('hidden_places');

  const StampCategory(this.wire);
  final String wire;

  static StampCategory fromWire(String? value) => values.firstWhere(
    (c) => c.wire == value,
    orElse: () => StampCategory.localExperiences,
  );
}

/// One place's stamp: collected by checking in there once.
class Stamp {
  const Stamp({
    required this.id,
    required this.category,
    required this.nameEn,
    required this.nameAr,
    required this.locationEn,
    required this.locationAr,
    required this.aboutEn,
    required this.aboutAr,
    required this.label,
    required this.image,
    required this.xp,
    required this.area,
    this.collectedAt,
    this.gemId,
  });

  final String id;
  final StampCategory category;
  final String nameEn;
  final String nameAr;
  final String locationEn;
  final String locationAr;

  /// "Why it is special".
  final String aboutEn;
  final String aboutAr;

  /// Short word printed on the stamp (`PHILAE`).
  final String label;
  final String image;
  final int xp;

  /// Where the check-in counts.
  final CheckInArea area;
  final DateTime? collectedAt;

  /// For a hidden place: the gem whose hunt leads to it. Its name, photo
  /// and place stay empty until that gem is discovered.
  final String? gemId;

  bool get isCollected => collectedAt != null;
  bool get isSecret => category == StampCategory.hiddenPlaces && !isCollected;

  String name(String lang) => _pick(lang, nameEn, nameAr);
  String location(String lang) => _pick(lang, locationEn, locationAr);
  String about(String lang) => _pick(lang, aboutEn, aboutAr);
}

/// The Passport home: rank, counts and the latest stamps.
class PassportSummary {
  const PassportSummary({
    required this.xp,
    required this.rank,
    required this.rankTitleEn,
    required this.rankTitleAr,
    required this.stamps,
    required this.totalStamps,
    required this.visited,
    required this.achievements,
    required this.recent,
  });

  final int xp;
  final int rank;
  final String rankTitleEn;
  final String rankTitleAr;

  /// Stamps collected, out of [totalStamps].
  final int stamps;
  final int totalStamps;

  /// Distinct places checked in (stamps and hidden gems).
  final int visited;

  /// Explorer achievements unlocked.
  final int achievements;

  /// Latest stamps, newest first (up to 3).
  final List<Stamp> recent;

  double get progress => totalStamps == 0 ? 0 : stamps / totalStamps;
  String rankTitle(String lang) => _pick(lang, rankTitleEn, rankTitleAr);
}

/// What an achievement is about (its icon).
enum AchievementKind {
  stamp('stamp'),
  temple('temple'),
  museum('museum'),
  island('island'),
  local('local'),
  collector('collector');

  const AchievementKind(this.wire);
  final String wire;

  static AchievementKind fromWire(String? value) => values.firstWhere(
    (k) => k.wire == value,
    orElse: () => AchievementKind.stamp,
  );
}

class Achievement {
  const Achievement({
    required this.id,
    required this.kind,
    required this.titleEn,
    required this.titleAr,
    required this.descriptionEn,
    required this.descriptionAr,
    required this.progress,
    required this.target,
    this.unlockedAt,
  });

  final String id;
  final AchievementKind kind;
  final String titleEn;
  final String titleAr;
  final String descriptionEn;
  final String descriptionAr;
  final int progress;
  final int target;
  final DateTime? unlockedAt;

  bool get isUnlocked => unlockedAt != null;
  String title(String lang) => _pick(lang, titleEn, titleAr);
  String description(String lang) => _pick(lang, descriptionEn, descriptionAr);
}

/// What a check-in returns.
class StampCheckIn {
  const StampCheckIn({
    required this.stamp,
    required this.xpAwarded,
    required this.unlocked,
  });

  final Stamp stamp;
  final int xpAwarded;

  /// Achievements this check-in unlocked (often none).
  final List<Achievement> unlocked;
}
