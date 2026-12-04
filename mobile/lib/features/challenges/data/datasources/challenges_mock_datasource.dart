import '../../../../core/errors/app_exception.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/network/upload.dart';
import 'challenges_datasource.dart';

/// Today's and this week's challenges, answering like contract v0.4. One
/// daily challenge starts claimed (40 XP), as in the design. Progress and
/// claims last for the session.
class ChallengesMockDataSource implements ChallengesDataSource {
  ChallengesMockDataSource({
    this.delay = const Duration(milliseconds: 400),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    _items = _seed();
  }

  final Duration delay;
  final DateTime Function() _now;
  late final List<Map<String, dynamic>> _items;

  Future<void> _wait() => Future<void>.delayed(delay);

  static const List<Map<String, String>> _places = [
    {'id': 'philae', 'name_en': 'Philae Temple', 'name_ar': 'معبد فيلة'},
    {
      'id': 'nubian_museum',
      'name_en': 'Nubian Museum',
      'name_ar': 'متحف النوبة',
    },
    {
      'id': 'elephantine',
      'name_en': 'Elephantine Island',
      'name_ar': 'جزيرة الفنتين',
    },
    {
      'id': 'nubian_village',
      'name_en': 'Gharb Soheil Nubian village',
      'name_ar': 'قرية غرب سهيل النوبية',
    },
  ];

  List<Map<String, dynamic>> _seed() {
    final now = _now();
    final endOfDay = DateTime(now.year, now.month, now.day + 1);
    final endOfWeek = DateTime(now.year, now.month, now.day + 5);
    Map<String, dynamic> c(
      String id,
      String period,
      String action,
      String titleEn,
      String titleAr,
      String descEn,
      String descAr,
      int xp, {
      int target = 1,
      String status = 'not_started',
      int progress = 0,
    }) => {
      'id': id,
      'period': period,
      'action': action,
      'title_en': titleEn,
      'title_ar': titleAr,
      'description_en': descEn,
      'description_ar': descAr,
      'xp': xp,
      'target': target,
      'progress': progress,
      'status': status,
      'ends_at': (period == 'daily' ? endOfDay : endOfWeek)
          .toUtc()
          .toIso8601String(),
      'places': action == 'visit' ? _places : const <Object>[],
    };
    return [
      c(
        'd_visit',
        'daily',
        'visit',
        'Visit a new place',
        'زُر مكانًا جديدًا',
        'Log a visit to a place you have not been to before.',
        'سجّل زيارة لمكان لم تزره من قبل.',
        40,
        status: 'claimed',
        progress: 1,
      ),
      c(
        'd_photo',
        'daily',
        'photo',
        'A photo of Aswan',
        'صورة من أسوان',
        'Add one photo you took in Aswan today.',
        'أضف صورة واحدة التقطتها في أسوان اليوم.',
        50,
      ),
      c(
        'd_review',
        'daily',
        'review',
        'A review that helps explorers',
        'مراجعة تفيد المستكشفين',
        'Write a useful review of at least 20 characters.',
        'اكتب مراجعة مفيدة من 20 حرفًا على الأقل.',
        60,
      ),
      c(
        'w_visits',
        'weekly',
        'visit',
        'Three places in one week',
        'ثلاثة أماكن في أسبوع',
        'Visit three different places in Aswan this week.',
        'زُر ثلاثة أماكن مختلفة في أسوان هذا الأسبوع.',
        150,
        target: 3,
      ),
      c(
        'w_photos',
        'weekly',
        'photo',
        'Two views of the Nile',
        'منظران للنيل',
        'Add two photos of the Nile from different places.',
        'أضف صورتين للنيل من مكانين مختلفين.',
        100,
        target: 2,
      ),
      c(
        'w_review',
        'weekly',
        'review',
        'Thank a local place',
        'اشكر مكانًا محليًا',
        'Write a review of a café, shop or guide you liked this week.',
        'اكتب مراجعة لمقهى أو متجر أو مرشد أعجبك هذا الأسبوع.',
        80,
      ),
    ];
  }

  Map<String, dynamic> _find(String id) {
    final item = _items.where((c) => c['id'] == id).firstOrNull;
    if (item == null) {
      throw const AppException(
        code: ErrorCodes.challengeNotFound,
        message: 'Challenge not found',
        statusCode: 404,
      );
    }
    final ended = DateTime.parse(item['ends_at'] as String).isBefore(_now());
    if (ended && !{'completed', 'claimed'}.contains(item['status'])) {
      item['status'] = 'expired';
    }
    return item;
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
  Future<List<Map<String, dynamic>>> getChallenges() async {
    await _wait();
    return [for (final c in _items) Map.of(_find(c['id'] as String))];
  }

  @override
  Future<Map<String, dynamic>> getChallenge(String id) async {
    await _wait();
    return Map.of(_find(id));
  }

  @override
  Future<Map<String, dynamic>> start(String id) async {
    await _wait();
    final c = _find(id);
    if (c['status'] == 'expired') _conflict(ErrorCodes.challengeExpired);
    if (c['status'] == 'not_started') c['status'] = 'in_progress';
    return Map.of(c);
  }

  @override
  Future<Map<String, dynamic>> logProgress(
    String id, {
    String? placeId,
    String? text,
    UploadFile? photo,
  }) async {
    await _wait();
    final c = _find(id);
    switch (c['status']) {
      case 'expired':
        _conflict(ErrorCodes.challengeExpired);
      case 'not_started':
        _conflict(ErrorCodes.challengeNotStarted);
      case 'completed' || 'claimed':
        _conflict(ErrorCodes.challengeAlreadyDone);
    }
    switch (c['action']) {
      case 'visit':
        final known = (c['places'] as List).any((p) => p['id'] == placeId);
        if (placeId == null) _invalid('place_id', 'REQUIRED');
        if (!known) _invalid('place_id', 'INVALID');
      case 'photo':
        if (photo == null) _invalid('photo', 'REQUIRED');
        final problem = checkUpload(photo);
        if (problem != null) _invalid('photo', problem);
      case 'review':
        final length = text?.trim().length ?? 0;
        if (length < 20) _invalid('text', 'TOO_SHORT');
        if (length > 500) _invalid('text', 'TOO_LONG');
    }
    final progress = (c['progress'] as int) + 1;
    c['progress'] = progress;
    if (progress >= (c['target'] as int)) c['status'] = 'completed';
    return Map.of(c);
  }

  @override
  Future<Map<String, dynamic>> claim(String id) async {
    await _wait();
    final c = _find(id);
    switch (c['status']) {
      case 'claimed':
        _conflict(ErrorCodes.alreadyClaimed);
      case 'completed':
        c['status'] = 'claimed';
        return {'challenge': Map.of(c), 'xp_awarded': c['xp']};
      case 'expired':
        _conflict(ErrorCodes.challengeExpired);
      default:
        _conflict(ErrorCodes.challengeNotCompleted);
    }
  }
}
