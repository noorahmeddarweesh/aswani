import '../../../places/data/mappers/place_mapper.dart';
import '../../domain/entities/recommendation.dart';
import '../models/recommendation_dto.dart';

extension RecommendationMapper on RecommendationItemDto {
  RecommendationItem toEntity() => RecommendationItem(
    place: place.toEntity(),
    locationLabel: locationLabel,
    reason: reason,
    reasonSource: reasonSource,
  );
}
