import '../../../places/data/models/place_dto.dart';

class RecommendationItemDto {
  const RecommendationItemDto({
    required this.place,
    required this.locationLabel,
    required this.reason,
    this.reasonSource,
  });

  factory RecommendationItemDto.fromJson(Map<String, dynamic> json) =>
      RecommendationItemDto(
        place: PlaceDto.fromJson(json['place'] as Map<String, dynamic>),
        locationLabel: json['location_label'] as String,
        reason: json['reason'] as String,
        reasonSource: json['reason_source'] as String?,
      );

  final PlaceDto place;
  final String locationLabel;
  final String reason;
  final String? reasonSource;
}

class RecommendationMetaDto {
  const RecommendationMetaDto({
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
  });

  factory RecommendationMetaDto.fromJson(Map<String, dynamic> json) =>
      RecommendationMetaDto(
        page: json['page'] as int? ?? 1,
        limit: json['limit'] as int? ?? 10,
        total: json['total'] as int? ?? 0,
        totalPages: json['total_pages'] as int? ?? 1,
      );

  final int page;
  final int limit;
  final int total;
  final int totalPages;
}

class RecommendationPageDto {
  const RecommendationPageDto({required this.data, required this.meta});

  factory RecommendationPageDto.fromJson(Map<String, dynamic> json) =>
      RecommendationPageDto(
        data: [
          for (final item in json['data'] as List<dynamic>? ?? const [])
            RecommendationItemDto.fromJson(item as Map<String, dynamic>),
        ],
        meta: RecommendationMetaDto.fromJson(
          json['meta'] as Map<String, dynamic>? ?? const {},
        ),
      );

  final List<RecommendationItemDto> data;
  final RecommendationMetaDto meta;
}
