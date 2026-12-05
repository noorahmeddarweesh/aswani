import '../../../../core/result/result.dart';
import '../entities/local_hero.dart';

abstract interface class LocalHeroRepository {
  Future<Result<LocalHero>> getJourney();
}
