import '../../../../core/assets/app_images.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/location/check_in.dart';
import '../../../../core/location/geo.dart';
import 'hidden_gems_datasource.dart';

/// In-memory Hidden Gems that follow contract v0.4 and its rules: clues
/// come one at a time, the destination only after every clue, and a gem is
/// discovered once, by checking in there.
///
/// Codes are `SYENU-<GEM ID>` (e.g. `SYENU-QUIET-ISLAND`); the mock also
/// accepts `SYENU-DEMO`.
class HiddenGemsMockDataSource implements HiddenGemsDataSource {
  HiddenGemsMockDataSource({
    this.delay = const Duration(milliseconds: 400),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    _revealed['quiet_island'] = 1;
  }

  final Duration delay;
  final DateTime Function() _now;

  static const String demoCode = 'SYENU-DEMO';

  /// Clues revealed per gem.
  final Map<String, int> _revealed = {};
  final Set<String> _destinationShown = {};
  final Map<String, DateTime> _discovered = {};

  Future<void> _wait() => Future<void>.delayed(delay);

  static final List<Map<String, dynamic>> _gems = [
    {
      'id': 'quiet_island',
      'category': 'quiet_nile',
      'teaser_title_en': 'Where islands whisper to the Nile',
      'teaser_title_ar': 'حيث تهمس الجزر للنيل',
      'teaser_body_en':
          'Away from the bustle, palms meet the water. Reveal the clues '
          'before uncovering the destination.',
      'teaser_body_ar':
          'بعيدًا عن الزحام، يلتقي النخيل بالماء. اكشف الأدلة قبل أن تعرف '
          'الوجهة.',
      'hunt_title_en': 'Follow the quiet of the water',
      'hunt_title_ar': 'اتبع هدوء الماء',
      'tag_en': 'Nile edge',
      'tag_ar': 'حافة النيل',
      'image': AppImages.elephantineIsland,
      'xp': 90,
      '_clues': [
        (
          'Look for where the city grows quiet and palms meet the water.',
          'ابحث عن المكان الذي تهدأ فيه المدينة ويلتقي فيه النخيل بالماء.',
        ),
        (
          'It sits along a local stretch of the Nile; ask about access '
              'before you set out.',
          'يقع على امتداد محلي للنيل؛ اسأل عن الوصول إليه قبل أن تنطلق.',
        ),
        (
          'From there you see an island across calm water.',
          'من هناك ترى جزيرة عبر مياه هادئة.',
        ),
      ],
      '_destination': {
        'name_en': 'A Quiet Island View',
        'name_ar': 'إطلالة هادئة على الجزيرة',
        'kind_en': 'Quiet Nile spot',
        'kind_ar': 'ركن هادئ على النيل',
        'difficulty': 'moderate',
        'area_en': 'Nile bank facing Elephantine, Aswan',
        'area_ar': 'ضفة النيل المقابلة لإلفنتين، أسوان',
        'story_en':
            'A bench under palms where locals come at sunset. Ask before '
            'you go: access and the best time change with the season.',
        'story_ar':
            'مقعد تحت النخيل يأتيه أهل المدينة وقت الغروب. اسأل قبل أن '
            'تذهب: الوصول وأفضل وقت يتغيران مع الموسم.',
        'map_label_en': 'Elephantine area · approximate',
        'map_label_ar': 'منطقة إلفنتين · تقريبي',
        'highlights': ['nile_view', 'local_tip', 'check_access'],
        'latitude': 24.0872,
        'longitude': 32.8895,
        'radius_m': 400,
      },
    },
    {
      'id': 'river_garden',
      'category': 'hidden_nature',
      'teaser_title_en': 'A garden the river keeps',
      'teaser_title_ar': 'حديقة يحرسها النهر',
      'teaser_body_en':
          'Shade, birdsong and trees from far away, all on the water.',
      'teaser_body_ar':
          'ظلال وتغريد طيور وأشجار من بلاد بعيدة، كلها فوق الماء.',
      'hunt_title_en': 'Follow the shade',
      'hunt_title_ar': 'اتبع الظل',
      'tag_en': 'Green island',
      'tag_ar': 'جزيرة خضراء',
      'image': AppImages.onboardingNile,
      'xp': 70,
      '_clues': [
        ('You can only reach it by boat.', 'لا تصل إليه إلا بالمركب.'),
        ('A British officer once planted it.', 'زرعه ضابط بريطاني ذات يوم.'),
        (
          'Look for the tallest palms in the middle of the river.',
          'ابحث عن أطول نخيل في وسط النهر.',
        ),
      ],
      '_destination': {
        'name_en': 'The Island Garden Path',
        'name_ar': 'ممشى حديقة الجزيرة',
        'kind_en': 'Hidden nature',
        'kind_ar': 'طبيعة مخفية',
        'difficulty': 'easy',
        'area_en': "Kitchener's Island, Aswan",
        'area_ar': 'جزيرة النباتات، أسوان',
        'story_en':
            'A quiet path at the far end of the island, under old trees.',
        'story_ar': 'ممشى هادئ في آخر الجزيرة، تحت أشجار قديمة.',
        'map_label_en': 'Botanical island · approximate',
        'map_label_ar': 'جزيرة النباتات · تقريبي',
        'highlights': ['quiet_place', 'photo_spot', 'nile_view'],
        'latitude': 24.0940,
        'longitude': 32.8848,
        'radius_m': 400,
      },
    },
    {
      'id': 'blue_door',
      'category': 'nubian_corners',
      'teaser_title_en': 'Colors behind the blue door',
      'teaser_title_ar': 'ألوان خلف الباب الأزرق',
      'teaser_body_en': 'A courtyard where every wall tells a story.',
      'teaser_body_ar': 'فناء يحكي كل جدار فيه حكاية.',
      'hunt_title_en': 'Follow the painted walls',
      'hunt_title_ar': 'اتبع الجدران الملوّنة',
      'tag_en': 'Nubian corner',
      'tag_ar': 'ركن نوبي',
      'image': AppImages.nubianVillage,
      'xp': 80,
      '_clues': [
        ('Cross to the west bank of the Nile.', 'اعبر إلى البر الغربي للنيل.'),
        (
          'Walk past the domes until the walls turn blue and yellow.',
          'امشِ بعد القباب حتى تصير الجدران زرقاء وصفراء.',
        ),
        (
          'The door is open to guests; knock and say hello.',
          'الباب مفتوح للضيوف؛ اطرق وألقِ التحية.',
        ),
      ],
      '_destination': {
        'name_en': 'A Painted Nubian Courtyard',
        'name_ar': 'فناء نوبي ملوّن',
        'kind_en': 'Nubian corner',
        'kind_ar': 'ركن نوبي',
        'difficulty': 'moderate',
        'area_en': 'Gharb Soheil, Aswan',
        'area_ar': 'غرب سهيل، أسوان',
        'story_en':
            'A family courtyard open to visitors, with tea and hand-painted '
            'walls. Be a good guest.',
        'story_ar': 'فناء عائلي مفتوح للزوار، فيه شاي وجدران مرسومة باليد. كن ضيفًا لطيفًا.',
        'map_label_en': 'Gharb Soheil · approximate',
        'map_label_ar': 'غرب سهيل · تقريبي',
        'highlights': ['local_tip', 'photo_spot', 'check_access'],
        'latitude': 24.1335,
        'longitude': 32.8710,
        'radius_m': 500,
      },
    },
    {
      'id': 'hibiscus_corner',
      'category': 'local_food',
      'teaser_title_en': 'Where the souq smells of hibiscus',
      'teaser_title_ar': 'حيث يفوح السوق برائحة الكركديه',
      'teaser_body_en': 'A small stall the locals never skip.',
      'teaser_body_ar': 'كشك صغير لا يتجاوزه أهل المدينة أبدًا.',
      'hunt_title_en': 'Follow the red cups',
      'hunt_title_ar': 'اتبع الأكواب الحمراء',
      'tag_en': 'Local taste',
      'tag_ar': 'طعم محلي',
      'image': AppImages.onboardingMarket,
      'xp': 60,
      '_clues': [
        (
          'Start at the north end of the old market street.',
          'ابدأ من الطرف الشمالي لشارع السوق القديم.',
        ),
        (
          'Look for sacks of dried red flowers.',
          'ابحث عن أجولة الزهور الحمراء المجففة.',
        ),
        (
          'Ask for it cold, with a little sugar.',
          'اطلبه باردًا، بقليل من السكر.',
        ),
      ],
      '_destination': {
        'name_en': 'The Hibiscus Corner',
        'name_ar': 'ركن الكركديه',
        'kind_en': 'Local taste',
        'kind_ar': 'طعم محلي',
        'difficulty': 'easy',
        'area_en': 'El Souq St, Aswan',
        'area_ar': 'شارع السوق، أسوان',
        'story_en': 'Cold karkadeh and a chat with the seller.',
        'story_ar': 'كركديه بارد ودردشة مع البائع.',
        'map_label_en': 'Aswan souq · approximate',
        'map_label_ar': 'سوق أسوان · تقريبي',
        'highlights': ['local_taste', 'local_tip'],
        'latitude': 24.0921,
        'longitude': 32.8992,
        'radius_m': 300,
      },
    },
  ];

  Map<String, dynamic> _find(String id) {
    final g = _gems.where((g) => g['id'] == id).firstOrNull;
    if (g == null) {
      throw const AppException(
        code: ErrorCodes.gemNotFound,
        message: 'Gem not found',
        statusCode: 404,
      );
    }
    return g;
  }

  int _clueCount(Map<String, dynamic> g) => (g['_clues'] as List).length;

  String _status(Map<String, dynamic> g) {
    final id = g['id'] as String;
    if (_discovered.containsKey(id)) return 'discovered';
    if (_destinationShown.contains(id)) return 'revealed';
    if ((_revealed[id] ?? 0) >= _clueCount(g)) return 'clues_revealed';
    return 'hunting';
  }

  /// The public fields, without clues or destination (lists).
  Map<String, dynamic> _row(Map<String, dynamic> g) => {
    for (final e in g.entries)
      if (!e.key.startsWith('_')) e.key: e.value,
    'clue_count': _clueCount(g),
    'revealed_count': _revealed[g['id']] ?? 0,
    'status': _status(g),
    'discovered_at': _discovered[g['id']]?.toUtc().toIso8601String(),
  };

  /// One gem: the clues revealed so far, and the destination once shown.
  Map<String, dynamic> _full(Map<String, dynamic> g) {
    final id = g['id'] as String;
    final clues = (g['_clues'] as List).cast<(String, String)>();
    final shown = _revealed[id] ?? 0;
    return {
      ..._row(g)..remove('revealed_count'),
      'clues': [
        for (var i = 0; i < shown; i++)
          {'number': i + 1, 'text_en': clues[i].$1, 'text_ar': clues[i].$2},
      ],
      'destination': _destinationShown.contains(id)
          ? Map<String, dynamic>.of(g['_destination'] as Map<String, dynamic>)
          : null,
    };
  }

  Never _conflict(String code) =>
      throw AppException(code: code, message: code, statusCode: 409);

  Never _invalid(String field, String code) => throw AppException(
    code: ErrorCodes.validation,
    message: 'Invalid $field',
    statusCode: 422,
    details: {field: code},
  );

  @override
  Future<List<Map<String, dynamic>>> getGems() async {
    await _wait();
    return [for (final g in _gems) _row(g)];
  }

  @override
  Future<Map<String, dynamic>> getSummary() async {
    await _wait();
    return {
      'discovered': _discovered.length,
      'total': _gems.length,
      'featured_id': 'quiet_island',
      'tip': {
        'author_name': 'Youssef El Nouby',
        'author_avatar': AppImages.homeGuide,
        'text_en':
            'Always ask locally about access and the right time to visit.',
        'text_ar': 'اسأل أهل المكان دائمًا عن الوصول وأنسب وقت للزيارة.',
      },
    };
  }

  @override
  Future<Map<String, dynamic>> getGem(String id) async {
    await _wait();
    return _full(_find(id));
  }

  @override
  Future<Map<String, dynamic>> revealClue(String id) async {
    await _wait();
    final g = _find(id);
    final shown = _revealed[id] ?? 0;
    if (shown >= _clueCount(g)) _conflict(ErrorCodes.noMoreClues);
    _revealed[id] = shown + 1;
    return _full(g);
  }

  @override
  Future<Map<String, dynamic>> revealDestination(String id) async {
    await _wait();
    final g = _find(id);
    if ((_revealed[id] ?? 0) < _clueCount(g)) {
      _conflict(ErrorCodes.cluesNotRevealed);
    }
    _destinationShown.add(id);
    return _full(g);
  }

  @override
  Future<Map<String, dynamic>> checkIn(
    String id,
    Map<String, dynamic> body,
  ) async {
    await _wait();
    final g = _find(id);
    if (_discovered.containsKey(id)) _conflict(ErrorCodes.alreadyDiscovered);
    if (!_destinationShown.contains(id)) _conflict(ErrorCodes.gemNotRevealed);
    final d = g['_destination'] as Map<String, dynamic>;
    switch (body['method']) {
      case 'gps':
        final lat = body['latitude'];
        final lng = body['longitude'];
        if (lat is! num || lng is! num) _invalid('location', 'REQUIRED');
        final area = CheckInArea(
          GeoPoint(
            (d['latitude'] as num).toDouble(),
            (d['longitude'] as num).toDouble(),
          ),
          radiusMeters: (d['radius_m'] as num).toDouble(),
        );
        if (!area.contains(GeoPoint(lat.toDouble(), lng.toDouble()))) {
          _invalid('location', 'TOO_FAR');
        }
      case 'code':
        final code = CheckInRules.normalize(body['code'] as String? ?? '');
        if (code.isEmpty) _invalid('code', 'REQUIRED');
        final own = 'SYENU-${id.toUpperCase().replaceAll('_', '-')}';
        if (code != own && code != demoCode) _invalid('code', 'INVALID');
      default:
        _invalid('method', 'INVALID');
    }
    _discovered[id] = _now();
    return {'gem': _full(g), 'xp_awarded': g['xp']};
  }
}
