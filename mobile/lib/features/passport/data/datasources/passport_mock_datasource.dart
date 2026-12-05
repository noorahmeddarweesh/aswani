import '../../../../core/assets/app_images.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/location/check_in.dart';
import '../../../../core/location/geo.dart';
import 'passport_datasource.dart';

/// In-memory Passport that follows contract v0.4 and its rules, so the app
/// works before the backend: codes, distance, one stamp per place, XP,
/// rank and achievements.
///
/// Every stamp's code is `SYENU-<CODE>` (e.g. `SYENU-PHILAE`). The mock also
/// accepts `SYENU-DEMO` everywhere, for demos far from Aswan.
class PassportMockDataSource implements PassportDataSource {
  PassportMockDataSource({
    this.delay = const Duration(milliseconds: 400),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final Duration delay;
  final DateTime Function() _now;

  static const String demoCode = 'SYENU-DEMO';

  int _xp = 1240;
  final Map<String, DateTime> _collected = {};
  final Map<String, DateTime> _unlocked = {};

  Future<void> _wait() => Future<void>.delayed(delay);

  static final List<Map<String, dynamic>> _stamps = [
    _stamp(
      'philae',
      'temples',
      'Philae Temple',
      'معبد فيلة',
      'Agilkia Island, Aswan',
      'جزيرة أجيليكا، أسوان',
      'The temple of Isis, moved stone by stone to save it from the Nile.',
      'معبد إيزيس، نُقل حجرًا حجرًا لينجو من مياه النيل.',
      'PHILAE',
      AppImages.philaeTemple,
      80,
      24.0255,
      32.8844,
    ),
    _stamp(
      'kom_ombo',
      'temples',
      'Kom Ombo Temple',
      'معبد كوم أمبو',
      'Kom Ombo, Aswan',
      'كوم أمبو، أسوان',
      'A double temple on the Nile, for Sobek and for Horus.',
      'معبد مزدوج على النيل، لسوبك وحورس.',
      'KOM OMBO',
      AppImages.onboardingTemple,
      80,
      24.4521,
      32.9284,
    ),
    _stamp(
      'nubian_museum',
      'museums',
      'Nubian Museum',
      'متحف النوبة',
      'Abtal El Tahrir St, Aswan',
      'شارع أبطال التحرير، أسوان',
      'Thousands of years of Nubian life, from the land under the lake.',
      'آلاف السنين من حياة النوبة، من الأرض التي غمرتها البحيرة.',
      'NUBIA',
      AppImages.nubianMuseum,
      60,
      24.0796,
      32.8888,
    ),
    _stamp(
      'elephantine',
      'islands',
      'Elephantine Island',
      'جزيرة إلفنتين',
      'The Nile, Aswan',
      'النيل، أسوان',
      'Aswan began here: ruins, a Nilometer and Nubian homes.',
      'هنا بدأت أسوان: آثار ومقياس للنيل وبيوت نوبية.',
      'ELEPHANTINE',
      AppImages.elephantineIsland,
      60,
      24.0877,
      32.8866,
    ),
    _stamp(
      'kitchener',
      'islands',
      "Kitchener's Island",
      'جزيرة النباتات',
      'The Nile, Aswan',
      'النيل، أسوان',
      'A botanical garden in the middle of the river.',
      'حديقة نباتات في قلب النهر.',
      'BOTANICAL',
      AppImages.onboardingNile,
      60,
      24.0940,
      32.8848,
    ),
    _stamp(
      'gharb_soheil',
      'local_experiences',
      'Gharb Soheil',
      'غرب سهيل',
      'West bank, Aswan',
      'البر الغربي، أسوان',
      'A Nubian village of painted homes and open doors.',
      'قرية نوبية ببيوت ملوّنة وأبواب مفتوحة.',
      'NUBIAN VILLAGE',
      AppImages.nubianVillage,
      70,
      24.1335,
      32.8710,
    ),
    _stamp(
      'felucca',
      'local_experiences',
      'Felucca at sunset',
      'فلوكة وقت الغروب',
      'Aswan Corniche',
      'كورنيش أسوان',
      'The slowest, best way to see the Nile.',
      'أبطأ وأجمل طريقة لترى النيل.',
      'FELUCCA',
      AppImages.homeHero,
      50,
      24.0889,
      32.8970,
    ),
    _stamp(
      'souq',
      'local_experiences',
      'Aswan Souq',
      'سوق أسوان',
      'El Souq St, Aswan',
      'شارع السوق، أسوان',
      'Spices, hibiscus and baskets in the old market street.',
      'توابل وكركديه وسلال في شارع السوق القديم.',
      'SOUQ',
      AppImages.onboardingMarket,
      50,
      24.0921,
      32.8992,
    ),
    // Hidden places: one per hidden gem. Discovering the gem collects them
    // on the server; until then the app gets no name, photo or place.
    for (final (gem, en, ar, label, image, lat, lng) in [
      (
        'quiet_island',
        'A Quiet Island View',
        'إطلالة هادئة على الجزيرة',
        'QUIET ISLAND',
        AppImages.elephantineIsland,
        24.0872,
        32.8895,
      ),
      (
        'river_garden',
        'The Island Garden Path',
        'ممشى حديقة الجزيرة',
        'GARDEN PATH',
        AppImages.onboardingNile,
        24.0940,
        32.8848,
      ),
      (
        'blue_door',
        'A Painted Nubian Courtyard',
        'فناء نوبي ملوّن',
        'BLUE DOOR',
        AppImages.nubianVillage,
        24.1335,
        32.8710,
      ),
      (
        'hibiscus_corner',
        'The Hibiscus Corner',
        'ركن الكركديه',
        'HIBISCUS',
        AppImages.onboardingMarket,
        24.0921,
        32.8992,
      ),
    ])
      {
        ..._stamp(
          'gem_$gem',
          'hidden_places',
          en,
          ar,
          'Aswan',
          'أسوان',
          'A place you found by following the clues.',
          'مكان وصلت إليه باتباع الأدلة.',
          label,
          image,
          90,
          lat,
          lng,
        ),
        'gem_id': gem,
      },
  ];

  /// Fields of a hidden place that stay secret until it is collected.
  static const _secret = [
    'name_en',
    'name_ar',
    'location_en',
    'location_ar',
    'about_en',
    'about_ar',
    'label',
    'image',
  ];

  static Map<String, dynamic> _stamp(
    String id,
    String category,
    String nameEn,
    String nameAr,
    String locationEn,
    String locationAr,
    String aboutEn,
    String aboutAr,
    String label,
    String image,
    int xp,
    double lat,
    double lng,
  ) => {
    'id': id,
    'category': category,
    'name_en': nameEn,
    'name_ar': nameAr,
    'location_en': locationEn,
    'location_ar': locationAr,
    'about_en': aboutEn,
    'about_ar': aboutAr,
    'label': label,
    'image': image,
    'xp': xp,
    'latitude': lat,
    'longitude': lng,
    'radius_m': CheckInArea.defaultRadius,
    // Server only: the code printed at the place. Never sent.
    '_code': 'SYENU-${label.replaceAll(' ', '')}',
  };

  static final List<Map<String, dynamic>> _achievements = [
    _achievement(
      'first_stamp',
      'stamp',
      'First stamp',
      'أول ختم',
      'Collect your first stamp anywhere in Aswan.',
      'اجمع أول ختم لك في أي مكان بأسوان.',
      1,
      (_) => true,
    ),
    _achievement(
      'temple_trail',
      'temple',
      'Temple trail',
      'درب المعابد',
      'Collect the stamps of both temples.',
      'اجمع ختمي المعبدين.',
      2,
      (s) => s['category'] == 'temples',
    ),
    _achievement(
      'island_hopper',
      'island',
      'Island hopper',
      'متنقّل بين الجزر',
      'Check in on two Nile islands.',
      'سجّل حضورك في جزيرتين على النيل.',
      2,
      (s) => s['category'] == 'islands',
    ),
    _achievement(
      'nubian_heart',
      'local',
      'Nubian heart',
      'قلب نوبي',
      'Visit the Nubian Museum and a Nubian village.',
      'زُر متحف النوبة وقرية نوبية.',
      2,
      (s) => s['id'] == 'nubian_museum' || s['id'] == 'gharb_soheil',
    ),
    _achievement(
      'collector',
      'collector',
      'Aswan collector',
      'جامع أسوان',
      'Collect five stamps.',
      'اجمع خمسة أختام.',
      5,
      (_) => true,
    ),
  ];

  static Map<String, dynamic> _achievement(
    String id,
    String kind,
    String titleEn,
    String titleAr,
    String descEn,
    String descAr,
    int target,
    bool Function(Map<String, dynamic> stamp) counts,
  ) => {
    'id': id,
    'kind': kind,
    'title_en': titleEn,
    'title_ar': titleAr,
    'description_en': descEn,
    'description_ar': descAr,
    'target': target,
    '_counts': counts,
  };

  static const List<(String, String)> _ranks = [
    ('Newcomer', 'وافد جديد'),
    ('Wanderer', 'متجوّل'),
    ('Pathfinder', 'مستكشف الدروب'),
    ('Nile Explorer', 'مستكشف النيل'),
    ('Aswan Insider', 'عارف بأسوان'),
    ('SYENU Legend', 'أسطورة SYENU'),
  ];

  int get _rank => (_xp ~/ 400 + 1).clamp(1, _ranks.length);

  Map<String, dynamic> _public(Map<String, dynamic> s) {
    final secret =
        s['category'] == 'hidden_places' && !_collected.containsKey(s['id']);
    return {
      for (final e in s.entries)
        if (!e.key.startsWith('_'))
          e.key: secret && _secret.contains(e.key) ? '' : e.value,
      'collected_at': _collected[s['id']]?.toUtc().toIso8601String(),
    };
  }

  Map<String, dynamic> _find(String id) {
    final s = _stamps.where((s) => s['id'] == id).firstOrNull;
    if (s == null) {
      throw const AppException(
        code: ErrorCodes.stampNotFound,
        message: 'Stamp not found',
        statusCode: 404,
      );
    }
    return s;
  }

  Map<String, dynamic> _achievementJson(Map<String, dynamic> a) {
    final counts = a['_counts'] as bool Function(Map<String, dynamic>);
    final progress = _stamps
        .where((s) => _collected.containsKey(s['id']) && counts(s))
        .length;
    return {
      for (final e in a.entries)
        if (!e.key.startsWith('_')) e.key: e.value,
      'progress': progress.clamp(0, a['target'] as int),
      'unlocked_at': _unlocked[a['id']]?.toUtc().toIso8601String(),
    };
  }

  Never _invalid(String field, String code) => throw AppException(
    code: ErrorCodes.validation,
    message: 'Invalid $field',
    statusCode: 422,
    details: {field: code},
  );

  @override
  Future<Map<String, dynamic>> getSummary() async {
    await _wait();
    final recent =
        _stamps.where((s) => _collected.containsKey(s['id'])).toList()..sort(
          (a, b) => _collected[b['id']]!.compareTo(_collected[a['id']]!),
        );
    final rank = _rank;
    return {
      'xp': _xp,
      'rank': rank,
      'rank_title_en': _ranks[rank - 1].$1,
      'rank_title_ar': _ranks[rank - 1].$2,
      'stamps': _collected.length,
      'total_stamps': _stamps.length,
      'visited': _collected.length,
      'achievements': _unlocked.length,
      'recent_stamps': [for (final s in recent.take(3)) _public(s)],
    };
  }

  @override
  Future<List<Map<String, dynamic>>> getStamps(String category) async {
    await _wait();
    return [
      for (final s in _stamps)
        if (s['category'] == category) _public(s),
    ];
  }

  @override
  Future<Map<String, dynamic>> getStamp(String id) async {
    await _wait();
    return _public(_find(id));
  }

  @override
  Future<List<Map<String, dynamic>>> getAchievements() async {
    await _wait();
    return [for (final a in _achievements) _achievementJson(a)];
  }

  @override
  Future<Map<String, dynamic>> checkIn(
    String id,
    Map<String, dynamic> body,
  ) async {
    await _wait();
    final stamp = _find(id);
    if (stamp['category'] == 'hidden_places') {
      // Collected by discovering its gem, not checked in here.
      throw const AppException(
        code: ErrorCodes.gemNotRevealed,
        message: 'Discover the gem first',
        statusCode: 409,
      );
    }
    if (_collected.containsKey(id)) {
      throw const AppException(
        code: ErrorCodes.alreadyCollected,
        message: 'Already collected',
        statusCode: 409,
      );
    }
    switch (body['method']) {
      case 'gps':
        final lat = body['latitude'];
        final lng = body['longitude'];
        if (lat is! num || lng is! num) _invalid('location', 'REQUIRED');
        final area = CheckInArea(
          GeoPoint(
            (stamp['latitude'] as num).toDouble(),
            (stamp['longitude'] as num).toDouble(),
          ),
          radiusMeters: (stamp['radius_m'] as num).toDouble(),
        );
        if (!area.contains(GeoPoint(lat.toDouble(), lng.toDouble()))) {
          _invalid('location', 'TOO_FAR');
        }
      case 'code':
        final code = CheckInRules.normalize(body['code'] as String? ?? '');
        if (code.isEmpty) _invalid('code', 'REQUIRED');
        if (code != stamp['_code'] && code != demoCode) {
          _invalid('code', 'INVALID');
        }
      default:
        _invalid('method', 'INVALID');
    }

    final now = _now();
    _collected[id] = now;
    final award = stamp['xp'] as int;
    _xp += award;
    final unlocked = <Map<String, dynamic>>[];
    for (final a in _achievements) {
      if (_unlocked.containsKey(a['id'])) continue;
      final json = _achievementJson(a);
      if ((json['progress'] as int) >= (a['target'] as int)) {
        _unlocked[a['id'] as String] = now;
        unlocked.add(_achievementJson(a));
      }
    }
    return {'stamp': _public(stamp), 'xp_awarded': award, 'unlocked': unlocked};
  }
}
