import '../../domain/entities/challenge.dart';

/// JSON shape of one challenge (snake_case), and its mapping.
class ChallengeDto {
  const ChallengeDto(this.json);

  final Map<String, dynamic> json;

  String _s(String key) => json[key] as String? ?? '';

  Challenge toEntity() => Challenge(
    id: json['id'] as String,
    period: ChallengePeriod.fromWire(json['period'] as String?),
    action: ChallengeAction.fromWire(json['action'] as String?),
    titleEn: _s('title_en'),
    titleAr: _s('title_ar'),
    descriptionEn: _s('description_en'),
    descriptionAr: _s('description_ar'),
    xp: json['xp'] as int? ?? 0,
    target: json['target'] as int? ?? 1,
    progress: json['progress'] as int? ?? 0,
    status: ChallengeStatus.fromWire(json['status'] as String?),
    endsAt:
        DateTime.tryParse(json['ends_at'] as String? ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    places: [
      for (final p in (json['places'] as List<dynamic>? ?? const []))
        ChallengePlace(
          id: (p as Map<String, dynamic>)['id'] as String,
          nameEn: p['name_en'] as String? ?? '',
          nameAr: p['name_ar'] as String? ?? '',
        ),
    ],
  );
}
