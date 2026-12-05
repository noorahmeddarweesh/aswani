import '../../../../core/location/check_in.dart';
import '../../../../core/location/geo.dart';
import '../../domain/entities/passport.dart';

/// JSON shapes of contract v0.4, Passport (snake_case), and their mapping.
abstract final class PassportDtos {
  static String _s(Map<String, dynamic> j, String key) =>
      j[key] as String? ?? '';

  static DateTime? _date(Object? v) =>
      v is String ? DateTime.tryParse(v) : null;

  static Stamp stamp(Map<String, dynamic> j) => Stamp(
    id: j['id'] as String,
    category: StampCategory.fromWire(j['category'] as String?),
    nameEn: _s(j, 'name_en'),
    nameAr: _s(j, 'name_ar'),
    locationEn: _s(j, 'location_en'),
    locationAr: _s(j, 'location_ar'),
    aboutEn: _s(j, 'about_en'),
    aboutAr: _s(j, 'about_ar'),
    label: _s(j, 'label'),
    image: _s(j, 'image'),
    xp: j['xp'] as int? ?? 0,
    area: CheckInArea(
      GeoPoint(
        (j['latitude'] as num? ?? 0).toDouble(),
        (j['longitude'] as num? ?? 0).toDouble(),
      ),
      radiusMeters: (j['radius_m'] as num? ?? CheckInArea.defaultRadius)
          .toDouble(),
    ),
    collectedAt: _date(j['collected_at']),
    gemId: j['gem_id'] as String?,
  );

  static PassportSummary summary(Map<String, dynamic> j) => PassportSummary(
    xp: j['xp'] as int? ?? 0,
    rank: j['rank'] as int? ?? 1,
    rankTitleEn: _s(j, 'rank_title_en'),
    rankTitleAr: _s(j, 'rank_title_ar'),
    stamps: j['stamps'] as int? ?? 0,
    totalStamps: j['total_stamps'] as int? ?? 0,
    visited: j['visited'] as int? ?? 0,
    achievements: j['achievements'] as int? ?? 0,
    recent: [
      for (final s in j['recent_stamps'] as List<dynamic>? ?? const [])
        stamp(s as Map<String, dynamic>),
    ],
  );

  static Achievement achievement(Map<String, dynamic> j) => Achievement(
    id: j['id'] as String,
    kind: AchievementKind.fromWire(j['kind'] as String?),
    titleEn: _s(j, 'title_en'),
    titleAr: _s(j, 'title_ar'),
    descriptionEn: _s(j, 'description_en'),
    descriptionAr: _s(j, 'description_ar'),
    progress: j['progress'] as int? ?? 0,
    target: j['target'] as int? ?? 1,
    unlockedAt: _date(j['unlocked_at']),
  );

  static StampCheckIn checkIn(Map<String, dynamic> j) => StampCheckIn(
    stamp: stamp(j['stamp'] as Map<String, dynamic>),
    xpAwarded: j['xp_awarded'] as int? ?? 0,
    unlocked: [
      for (final a in j['unlocked'] as List<dynamic>? ?? const [])
        achievement(a as Map<String, dynamic>),
    ],
  );
}
