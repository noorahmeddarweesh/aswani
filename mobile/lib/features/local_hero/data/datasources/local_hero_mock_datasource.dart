import 'local_hero_datasource.dart';

/// The design's sample journey: 85 Reputation Points, 165 to Local Expert.
class LocalHeroMockDataSource implements LocalHeroDataSource {
  LocalHeroMockDataSource({this.delay = const Duration(milliseconds: 400)});

  final Duration delay;

  @override
  Future<Map<String, dynamic>> getJourney() async {
    await Future<void>.delayed(delay);
    return {
      'points': 85,
      'accepted_contributions': 2,
      'helpful_photo_sets': 1,
      'milestones': [
        {
          'id': 'newcomer',
          'title_en': 'Newcomer',
          'title_ar': 'وافد جديد',
          'points': 0,
        },
        {
          'id': 'helping_hand',
          'title_en': 'Helping hand',
          'title_ar': 'يد عون',
          'points': 50,
        },
        {
          'id': 'local_expert',
          'title_en': 'Local Expert',
          'title_ar': 'الخبير المحلي',
          'points': 250,
        },
        {
          'id': 'aswan_guardian',
          'title_en': 'Aswan Guardian',
          'title_ar': 'حارس أسوان',
          'points': 500,
        },
      ],
    };
  }
}
