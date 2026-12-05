import '../../../../core/result/guard.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/local_hero.dart';
import '../../domain/repositories/local_hero_repository.dart';
import '../datasources/local_hero_datasource.dart';

class LocalHeroRepositoryImpl implements LocalHeroRepository {
  LocalHeroRepositoryImpl(this._source);

  final LocalHeroDataSource _source;

  static String _s(Map<String, dynamic> j, String k) => j[k] as String? ?? '';

  @override
  Future<Result<LocalHero>> getJourney() => guard(() async {
    final j = await _source.getJourney();
    return LocalHero(
      points: j['points'] as int? ?? 0,
      acceptedContributions: j['accepted_contributions'] as int? ?? 0,
      helpfulPhotoSets: j['helpful_photo_sets'] as int? ?? 0,
      milestones: [
        for (final m in j['milestones'] as List<dynamic>? ?? const [])
          HeroMilestone(
            id: (m as Map<String, dynamic>)['id'] as String,
            titleEn: _s(m, 'title_en'),
            titleAr: _s(m, 'title_ar'),
            points: m['points'] as int? ?? 0,
          ),
      ]..sort((a, b) => a.points.compareTo(b.points)),
    );
  });
}
