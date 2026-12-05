import '../../../../core/location/check_in.dart';
import '../../../../core/location/geo.dart';
import '../../domain/entities/hidden_gem.dart';

/// JSON shapes of contract v0.4, Hidden Gems (snake_case), and their mapping.
abstract final class HiddenGemDtos {
  static String _s(Map<String, dynamic> j, String key) =>
      j[key] as String? ?? '';

  static HiddenGem gem(Map<String, dynamic> j) {
    final d = j['destination'];
    return HiddenGem(
      id: j['id'] as String,
      category: GemCategory.fromWire(j['category'] as String?),
      teaserTitleEn: _s(j, 'teaser_title_en'),
      teaserTitleAr: _s(j, 'teaser_title_ar'),
      teaserBodyEn: _s(j, 'teaser_body_en'),
      teaserBodyAr: _s(j, 'teaser_body_ar'),
      huntTitleEn: _s(j, 'hunt_title_en'),
      huntTitleAr: _s(j, 'hunt_title_ar'),
      tagEn: _s(j, 'tag_en'),
      tagAr: _s(j, 'tag_ar'),
      image: _s(j, 'image'),
      xp: j['xp'] as int? ?? 0,
      clueCount: j['clue_count'] as int? ?? 0,
      status: GemStatus.fromWire(j['status'] as String?),
      clues: [
        for (final c in j['clues'] as List<dynamic>? ?? const [])
          GemClue(
            number: (c as Map<String, dynamic>)['number'] as int,
            textEn: _s(c, 'text_en'),
            textAr: _s(c, 'text_ar'),
          ),
      ],
      destination: d is Map<String, dynamic> ? destination(d) : null,
      discoveredAt: DateTime.tryParse(j['discovered_at'] as String? ?? ''),
    );
  }

  static GemDestination destination(Map<String, dynamic> j) => GemDestination(
    nameEn: _s(j, 'name_en'),
    nameAr: _s(j, 'name_ar'),
    kindEn: _s(j, 'kind_en'),
    kindAr: _s(j, 'kind_ar'),
    difficulty: GemDifficulty.fromWire(j['difficulty'] as String?),
    areaEn: _s(j, 'area_en'),
    areaAr: _s(j, 'area_ar'),
    storyEn: _s(j, 'story_en'),
    storyAr: _s(j, 'story_ar'),
    mapLabelEn: _s(j, 'map_label_en'),
    mapLabelAr: _s(j, 'map_label_ar'),
    highlights: [
      for (final h in j['highlights'] as List<dynamic>? ?? const [])
        ?GemHighlight.fromWire(h as String?),
    ],
    checkInArea: CheckInArea(
      GeoPoint(
        (j['latitude'] as num? ?? 0).toDouble(),
        (j['longitude'] as num? ?? 0).toDouble(),
      ),
      radiusMeters: (j['radius_m'] as num? ?? CheckInArea.defaultRadius)
          .toDouble(),
    ),
  );

  static GemSummary summaryRow(Map<String, dynamic> j) =>
      GemSummary(gem: gem(j), revealedCount: j['revealed_count'] as int? ?? 0);

  static GemsHub hub(
    List<Map<String, dynamic>> list,
    Map<String, dynamic> summary,
  ) {
    final tip = summary['tip'];
    return GemsHub(
      gems: [for (final j in list) summaryRow(j)],
      discovered: summary['discovered'] as int? ?? 0,
      total: summary['total'] as int? ?? list.length,
      featuredId: summary['featured_id'] as String?,
      tip: tip is Map<String, dynamic>
          ? GemTip(
              authorName: _s(tip, 'author_name'),
              authorAvatar: tip['author_avatar'] as String?,
              textEn: _s(tip, 'text_en'),
              textAr: _s(tip, 'text_ar'),
            )
          : null,
    );
  }
}
