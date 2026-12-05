import '../../../../core/location/check_in.dart';

String _pick(String lang, String en, String ar) =>
    lang == 'ar' && ar.isNotEmpty ? ar : en;

enum GemCategory {
  hiddenNature('hidden_nature'),
  nubianCorners('nubian_corners'),
  localFood('local_food'),
  quietNile('quiet_nile');

  const GemCategory(this.wire);
  final String wire;

  static GemCategory fromWire(String? value) => values.firstWhere(
    (c) => c.wire == value,
    orElse: () => GemCategory.hiddenNature,
  );
}

/// Where the hunt is: clues first, then the destination, then the visit.
enum GemStatus {
  /// Some clues are still hidden.
  hunting('hunting'),

  /// Every clue is out; the destination is not revealed yet.
  cluesRevealed('clues_revealed'),

  /// The destination is known; a check-in there discovers the gem.
  revealed('revealed'),

  /// Checked in: found.
  discovered('discovered');

  const GemStatus(this.wire);
  final String wire;

  static GemStatus fromWire(String? value) => values.firstWhere(
    (s) => s.wire == value,
    orElse: () => GemStatus.hunting,
  );

  bool get destinationKnown => this == revealed || this == discovered;
}

enum GemDifficulty {
  easy('easy'),
  moderate('moderate'),
  hard('hard');

  const GemDifficulty(this.wire);
  final String wire;

  static GemDifficulty fromWire(String? value) => values.firstWhere(
    (d) => d.wire == value,
    orElse: () => GemDifficulty.moderate,
  );
}

/// The small tiles on a revealed gem.
enum GemHighlight {
  nileView('nile_view'),
  localTip('local_tip'),
  checkAccess('check_access'),
  photoSpot('photo_spot'),
  localTaste('local_taste'),
  quietPlace('quiet_place');

  const GemHighlight(this.wire);
  final String wire;

  static GemHighlight? fromWire(String? value) =>
      values.where((h) => h.wire == value).firstOrNull;
}

class GemClue {
  const GemClue({
    required this.number,
    required this.textEn,
    required this.textAr,
  });

  final int number;
  final String textEn;
  final String textAr;

  String text(String lang) => _pick(lang, textEn, textAr);
}

/// What the hunt leads to. Only sent once it is revealed.
class GemDestination {
  const GemDestination({
    required this.nameEn,
    required this.nameAr,
    required this.kindEn,
    required this.kindAr,
    required this.difficulty,
    required this.areaEn,
    required this.areaAr,
    required this.storyEn,
    required this.storyAr,
    required this.mapLabelEn,
    required this.mapLabelAr,
    required this.highlights,
    required this.checkInArea,
  });

  final String nameEn;
  final String nameAr;

  /// "Quiet Nile spot".
  final String kindEn;
  final String kindAr;
  final GemDifficulty difficulty;

  /// "Nile bank near Elephantine, Aswan".
  final String areaEn;
  final String areaAr;
  final String storyEn;
  final String storyAr;

  /// Label on the area preview: the area, never an exact point.
  final String mapLabelEn;
  final String mapLabelAr;
  final List<GemHighlight> highlights;
  final CheckInArea checkInArea;

  String name(String lang) => _pick(lang, nameEn, nameAr);
  String kind(String lang) => _pick(lang, kindEn, kindAr);
  String area(String lang) => _pick(lang, areaEn, areaAr);
  String story(String lang) => _pick(lang, storyEn, storyAr);
  String mapLabel(String lang) => _pick(lang, mapLabelEn, mapLabelAr);
}

class HiddenGem {
  const HiddenGem({
    required this.id,
    required this.category,
    required this.teaserTitleEn,
    required this.teaserTitleAr,
    required this.teaserBodyEn,
    required this.teaserBodyAr,
    required this.huntTitleEn,
    required this.huntTitleAr,
    required this.tagEn,
    required this.tagAr,
    required this.image,
    required this.xp,
    required this.clueCount,
    required this.status,
    this.clues = const [],
    this.destination,
    this.discoveredAt,
  });

  final String id;
  final GemCategory category;

  /// "Where islands whisper to the Nile": shown before the reveal.
  final String teaserTitleEn;
  final String teaserTitleAr;
  final String teaserBodyEn;
  final String teaserBodyAr;

  /// "Follow the quiet of the water": the clue page headline.
  final String huntTitleEn;
  final String huntTitleAr;

  /// "Nile edge".
  final String tagEn;
  final String tagAr;
  final String image;
  final int xp;
  final int clueCount;
  final GemStatus status;

  /// Only the clues revealed so far (none in lists).
  final List<GemClue> clues;
  final GemDestination? destination;
  final DateTime? discoveredAt;

  int get revealedCount => clues.length;

  String teaserTitle(String lang) => _pick(lang, teaserTitleEn, teaserTitleAr);
  String teaserBody(String lang) => _pick(lang, teaserBodyEn, teaserBodyAr);
  String huntTitle(String lang) => _pick(lang, huntTitleEn, huntTitleAr);
  String tag(String lang) => _pick(lang, tagEn, tagAr);
}

/// List rows carry the number of clues revealed instead of the clues.
class GemSummary {
  const GemSummary({required this.gem, required this.revealedCount});

  final HiddenGem gem;
  final int revealedCount;
}

class GemTip {
  const GemTip({
    required this.authorName,
    required this.textEn,
    required this.textAr,
    this.authorAvatar,
  });

  final String authorName;
  final String? authorAvatar;
  final String textEn;
  final String textAr;

  String text(String lang) => _pick(lang, textEn, textAr);
}

/// The Hidden Gems Hunter page.
class GemsHub {
  const GemsHub({
    required this.gems,
    required this.discovered,
    required this.total,
    this.featuredId,
    this.tip,
  });

  final List<GemSummary> gems;
  final int discovered;
  final int total;
  final String? featuredId;
  final GemTip? tip;

  GemSummary? get featured =>
      gems.where((g) => g.gem.id == featuredId).firstOrNull ?? gems.firstOrNull;

  double get progress => total == 0 ? 0 : discovered / total;
}

class GemCheckIn {
  const GemCheckIn({required this.gem, required this.xpAwarded});

  final HiddenGem gem;
  final int xpAwarded;
}
