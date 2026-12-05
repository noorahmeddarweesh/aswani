import '../../../../core/assets/app_images.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/errors/failure.dart';
import 'leaderboard_datasource.dart';

/// In-memory boards that follow contract v0.4: explorers and teams by XP,
/// contributors by Reputation Points, per week, month or all time.
class LeaderboardMockDataSource implements LeaderboardDataSource {
  LeaderboardMockDataSource({
    this.delay = const Duration(milliseconds: 400),
    this.meName = 'You',
  });

  final Duration delay;

  /// The signed-in user's name, as the server would know it.
  final String meName;

  static const _scale = {'weekly': 1, 'monthly': 2, 'all_time': 5};

  // (id, name, avatar, weekly XP, explorer rank)
  static const _explorers = [
    ('u_mariam', 'Mariam Hassan', AppImages.homeGuide, 2400, 7),
    ('u_omar', 'Omar Ali', null, 2100, 6),
    ('u_sara', 'Sara Mahmoud', null, 1800, 5),
    ('me', '', null, 1280, 4),
    ('u_youssef', 'Youssef Nouby', null, 1100, 4),
    ('u_nada', 'Nada Fathy', null, 950, 3),
    ('u_karim', 'Karim Adel', null, 800, 3),
  ];

  // (id, name, weekly reputation points)
  static const _contributors = [
    ('u_mariam', 'Mariam Hassan', 186),
    ('u_sara', 'Sara Mahmoud', 150),
    ('u_omar', 'Omar Ali', 120),
    ('u_karim', 'Karim Adel', 64),
    ('me', '', 17),
  ];

  // (id, name, weekly team XP)
  static const _teams = [
    ('t_nile', 'Nile Friends', 1800),
    ('t_nubia', 'Nubia Explorers', 1400),
    ('t_south', 'South Team', 1100),
    ('t_sun', 'Sun Seekers', 900),
  ];

  Future<void> _wait() => Future<void>.delayed(delay);

  List<Map<String, dynamic>> _rows(String board, String period) {
    final k = _scale[period] ?? 1;
    final rows = <Map<String, dynamic>>[
      if (board == 'explorers')
        for (final (id, name, avatar, xp, rank) in _explorers)
          {
            'id': id,
            'name': id == 'me' ? meName : name,
            'avatar': avatar,
            'value': xp * k,
            'explorer_rank': rank,
            'is_me': id == 'me',
          }
      else if (board == 'contributors')
        for (final (id, name, points) in _contributors)
          {
            'id': id,
            'name': id == 'me' ? meName : name,
            'value': points * k,
            'is_me': id == 'me',
          }
      else
        for (final (id, name, xp) in _teams)
          {'id': id, 'name': name, 'value': xp * k, 'is_me': false},
    ]..sort((a, b) => (b['value'] as int).compareTo(a['value'] as int));
    for (final (i, r) in rows.indexed) {
      r['rank'] = i + 1;
    }
    return rows;
  }

  void _check(String board, String period) {
    if (!const ['explorers', 'contributors', 'teams'].contains(board) ||
        !_scale.containsKey(period)) {
      throw const AppException(
        code: ErrorCodes.validation,
        message: 'Unknown board or period',
        statusCode: 422,
        details: {'board': 'INVALID'},
      );
    }
  }

  @override
  Future<Map<String, dynamic>> getBoard(String board, String period) async {
    await _wait();
    _check(board, period);
    final rows = _rows(board, period);
    return {
      'board': board,
      'period': period,
      'entries': rows.take(10).toList(),
      'me': null,
    };
  }

  @override
  Future<Map<String, dynamic>> getEntry(
    String board,
    String id,
    String period,
  ) async {
    await _wait();
    _check(board, period);
    final row = _rows(board, period).where((r) => r['id'] == id).firstOrNull;
    if (row == null) {
      throw const AppException(
        code: ErrorCodes.leaderNotFound,
        message: 'Not on this board',
        statusCode: 404,
      );
    }
    final value = row['value'] as int;
    return {
      'board': board,
      'entry': row,
      // Toward the next 1000 (XP) or 250 (reputation): illustrative.
      'progress': board == 'contributors'
          ? (value % 250) / 250
          : (value % 1000) / 1000,
      'achievements': [
        {
          'title_en': 'A new step in exploring',
          'title_ar': 'خطوة جديدة في الاستكشاف',
          'date': '2026-12-01',
        },
        {
          'title_en': 'Temple trail',
          'title_ar': 'درب المعابد',
          'date': '2026-11-24',
        },
      ],
    };
  }
}
