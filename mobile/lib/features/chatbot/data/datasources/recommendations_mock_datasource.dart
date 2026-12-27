import '../../../../core/assets/app_images.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/errors/failure.dart';
import '../models/recommendation_dto.dart';
import 'recommendations_datasource.dart';

class RecommendationsMockDataSource implements RecommendationsDataSource {
  RecommendationsMockDataSource({
    this.delay = const Duration(milliseconds: 400),
  });

  final Duration delay;

  static const List<Map<String, dynamic>> _seed = [
    {
      'interest': 'history',
      'place': {
        'id': 'philae',
        'category': 'history',
        'name_en': 'Philae Temple',
        'name_ar': 'معبد فيلة',
        'label_en': 'Heritage & history',
        'label_ar': 'تراث وتاريخ',
        'tagline_en': 'History on an island',
        'tagline_ar': 'تاريخ على جزيرة',
        'city_en': 'Aswan',
        'city_ar': 'أسوان',
        'image': AppImages.philaeTemple,
        'is_curated': true,
        'is_editors_pick': true,
        'is_bookmarked': false,
      },
      'location_label': 'Aswan, Nile Bank',
      'reason': 'A timeless temple reached by a quiet Nile crossing.',
    },
    {
      'interest': 'nubian',
      'place': {
        'id': 'nubian-village',
        'category': 'nubian',
        'name_en': 'Nubian Village',
        'name_ar': 'القرية النوبية',
        'label_en': 'Local culture',
        'label_ar': 'ثقافة محلية',
        'tagline_en': 'Colours, music and hospitality',
        'tagline_ar': 'ألوان وموسيقى وكرم ضيافة',
        'city_en': 'Aswan',
        'city_ar': 'أسوان',
        'image': AppImages.nubianVillage,
        'is_curated': true,
        'is_bookmarked': false,
      },
      'location_label': 'West Bank, Aswan',
      'reason': 'Colourful streets, warm welcomes and stories of Nubian life.',
    },
    {
      'interest': 'nature',
      'place': {
        'id': 'elephantine',
        'category': 'nature',
        'name_en': 'Elephantine Island',
        'name_ar': 'جزيرة إلفنتين',
        'label_en': 'Nature & local life',
        'label_ar': 'طبيعة وحياة محلية',
        'tagline_en': 'Nile & local life',
        'tagline_ar': 'النيل والحياة المحلية',
        'city_en': 'Aswan',
        'city_ar': 'أسوان',
        'image': AppImages.elephantineIsland,
        'is_curated': true,
        'is_bookmarked': false,
      },
      'location_label': 'Elephantine Island, Aswan',
      'reason': 'A green Nile island with easy walks and river views.',
    },
  ];

  @override
  Future<RecommendationPageDto> getRecommendations({
    required String interest,
    String? query,
    int page = 1,
    int limit = 10,
  }) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (page < 1 || limit < 1 || limit > 50) {
      throw const AppException(
        code: ErrorCodes.validation,
        statusCode: 422,
        message: 'Invalid pagination parameters',
      );
    }

    final q = query?.trim().toLowerCase();
    final filtered = _seed.where((entry) {
      if (interest.isNotEmpty && entry['interest'] != interest) return false;
      if (q == null || q.isEmpty) return true;
      final place = entry['place'] as Map<String, dynamic>;
      final searchable = [
        place['name_en'],
        place['name_ar'],
        place['label_en'],
        place['label_ar'],
        entry['location_label'],
        entry['reason'],
      ].whereType<String>().join(' ').toLowerCase();
      return searchable.contains(q);
    }).toList();

    final total = filtered.length;
    final totalPages = (total / limit).ceil().clamp(1, 9999);
    final start = (page - 1) * limit;
    final items = start < total
        ? filtered.skip(start).take(limit).map((entry) {
            final item = <String, dynamic>{
              'place': entry['place'],
              'location_label': entry['location_label'],
              'reason': entry['reason'],
            };
            return RecommendationItemDto.fromJson(item);
          }).toList()
        : <RecommendationItemDto>[];

    return RecommendationPageDto(
      data: items,
      meta: RecommendationMetaDto(
        page: page,
        limit: limit,
        total: total,
        totalPages: totalPages,
      ),
    );
  }
}
