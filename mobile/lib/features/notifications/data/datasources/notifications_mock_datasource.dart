import '../../../../core/errors/app_exception.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/pagination/paged.dart';
import 'notifications_datasource.dart';

/// Notifications answering like contract v0.4: six unread, from today back
/// to last week, in both languages. Reads and "clear" last for the session.
class NotificationsMockDataSource implements NotificationsDataSource {
  NotificationsMockDataSource({
    this.delay = const Duration(milliseconds: 400),
    this.pageSize = kPageSize,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    _items = _seed();
  }

  final Duration delay;
  final int pageSize;
  final DateTime Function() _now;
  late List<Map<String, dynamic>> _items;

  String _ago(Duration d) => _now().toUtc().subtract(d).toIso8601String();

  List<Map<String, dynamic>> _seed() => [
    {
      'id': 'n_team',
      'type': 'team',
      'title_en': 'An invitation to explore together',
      'title_ar': 'دعوة للاستكشاف معًا',
      'body_en': 'Nile Friends invited you to join their team.',
      'body_ar': 'دعاك فريق أصدقاء النيل للانضمام إليهم.',
      'created_at': _ago(const Duration(hours: 1)),
      'is_read': false,
    },
    {
      'id': 'n_contribution',
      'type': 'contribution',
      'title_en': 'Contribution accepted',
      'title_ar': 'تم قبول مساهمتك',
      'body_en': 'Your café location update earned 25 reputation points.',
      'body_ar': 'حصل تحديث موقع المقهى على 25 نقطة سمعة.',
      'ref_id': 'c_1',
      'created_at': _ago(const Duration(hours: 1, minutes: 20)),
      'is_read': false,
    },
    {
      'id': 'n_mission',
      'type': 'challenge',
      'title_en': 'A new daily mission',
      'title_ar': 'مهمة يومية جديدة',
      'body_en': 'Add one photo you took in Aswan today.',
      'body_ar': 'أضف صورة واحدة التقطتها في أسوان اليوم.',
      'created_at': _ago(const Duration(hours: 2)),
      'is_read': false,
      'ref_id': 'd_photo',
    },
    {
      'id': 'n_reward',
      'type': 'reward',
      'title_en': 'A new digital reward',
      'title_ar': 'مكافأة رقمية جديدة',
      'body_en': 'A Nile photo frame is waiting in the Rewards Store.',
      'body_ar': 'إطار صور النيل في انتظارك في متجر المكافآت.',
      'created_at': _ago(const Duration(hours: 3)),
      'is_read': false,
    },
    {
      'id': 'n_ranking',
      'type': 'ranking',
      'title_en': 'Weekly rankings updated',
      'title_ar': 'تم تحديث ترتيب الأسبوع',
      'body_en': 'See where you stand among this week\'s explorers.',
      'body_ar': 'اعرف ترتيبك بين مستكشفي هذا الأسبوع.',
      'created_at': _ago(const Duration(days: 1, hours: 1)),
      'is_read': false,
    },
    {
      'id': 'n_quiz',
      'type': 'quiz',
      'title_en': 'Exploration XP',
      'title_ar': 'نقاط خبرة جديدة',
      'body_en':
          'History of Aswan: you earned 40 XP toward your Explorer rank.',
      'body_ar': 'تاريخ أسوان: حصلت على 40 نقطة خبرة نحو رتبة المستكشف.',
      'created_at': _ago(const Duration(days: 1, hours: 2)),
      'is_read': false,
    },
    {
      'id': 'n_source',
      'type': 'contribution',
      'title_en': 'A contribution needs a source',
      'title_ar': 'مساهمة تحتاج إلى مصدر',
      'body_en':
          'Add a trusted reference to your craft workshop and send it '
          'again.',
      'body_ar': 'أضف مرجعًا موثوقًا لمساهمة ورشة الحِرف وأرسلها مرة أخرى.',
      'ref_id': 'c_2',
      'created_at': _ago(const Duration(days: 1, hours: 4)),
      'is_read': true,
    },
    {
      'id': 'n_comment',
      'type': 'community',
      'title_en': 'A new comment on your post',
      'title_ar': 'تعليق جديد على منشورك',
      'body_en': 'Omar replied to your Nubian village photo.',
      'body_ar': 'ردّ عمر على صورتك من القرية النوبية.',
      'ref_id': 'p_1',
      'created_at': _ago(const Duration(days: 3)),
      'is_read': true,
    },
    {
      'id': 'n_badge',
      'type': 'achievement',
      'title_en': 'An Explorer badge',
      'title_ar': 'شارة مستكشف',
      'body_en': 'See how close you are to your next achievement.',
      'body_ar': 'اعرف كم تبقّى على إنجازك القادم.',
      'created_at': _ago(const Duration(days: 3, hours: 2)),
      'is_read': true,
    },
    {
      'id': 'n_gem',
      'type': 'hidden_gem',
      'title_en': 'A hidden gem awaits',
      'title_ar': 'كنز مخفي في انتظارك',
      'body_en': 'Reveal the clues to a quiet spot by the Nile.',
      'body_ar': 'اكشف أدلة مكان هادئ على ضفاف النيل.',
      'created_at': _ago(const Duration(days: 4)),
      'is_read': true,
      'ref_id': 'quiet_island',
    },
    {
      'id': 'n_guide',
      'type': 'guide_request',
      'title_en': 'Your guide request was received',
      'title_ar': 'تم استلام طلب المرشد',
      'body_en': 'Youssef El Nuby will reply within 24 hours.',
      'body_ar': 'سيرد يوسف النوبي خلال 24 ساعة.',
      'created_at': _ago(const Duration(days: 6)),
      'is_read': true,
    },
  ];

  Future<void> _wait() => Future<void>.delayed(delay);

  @override
  Future<Paged<Map<String, dynamic>>> getNotifications({int page = 1}) async {
    await _wait();
    final start = (page - 1) * pageSize;
    final items = start >= _items.length
        ? <Map<String, dynamic>>[]
        : _items.skip(start).take(pageSize).toList();
    final totalPages = _items.isEmpty
        ? 1
        : (_items.length + pageSize - 1) ~/ pageSize;
    return Paged(
      items: [for (final i in items) Map.of(i)],
      page: page,
      totalPages: totalPages,
      total: _items.length,
    );
  }

  @override
  Future<int> getUnreadCount() async {
    await _wait();
    return _items.where((i) => i['is_read'] != true).length;
  }

  @override
  Future<void> markRead(String id) async {
    await _wait();
    final item = _items.where((i) => i['id'] == id).firstOrNull;
    if (item == null) {
      throw const AppException(
        code: ErrorCodes.notificationNotFound,
        message: 'Notification not found',
        statusCode: 404,
      );
    }
    item['is_read'] = true;
  }

  @override
  Future<void> markAllRead() async {
    await _wait();
    for (final i in _items) {
      i['is_read'] = true;
    }
  }

  @override
  Future<void> clearAll() async {
    await _wait();
    _items = [];
  }
}
