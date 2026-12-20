import '../../domain/entities/leaderboard.dart';

/// JSON shapes of contract v0.4, Leaderboard (snake_case), and mapping.
abstract final class LeaderboardDtos {
  static LeaderEntry entry(Map<String, dynamic> j) => LeaderEntry(
    id: j['id'] as String,
    rank: j['rank'] as int? ?? 0,
    name: j['name'] as String? ?? '',
    avatar: j['avatar'] as String?,
    value: j['value'] as int? ?? 0,
    explorerRank: j['explorer_rank'] as int?,
    isMe: j['is_me'] as bool? ?? false,
  );

  static Leaderboard board(Map<String, dynamic> j) => Leaderboard(
    board: LeaderBoard.fromWire(j['board'] as String?),
    period: LeaderPeriod.fromWire(j['period'] as String?),
    entries: [
      for (final e in j['entries'] as List<dynamic>? ?? const [])
        entry(e as Map<String, dynamic>),
    ],
    me: j['me'] is Map<String, dynamic>
        ? entry(j['me'] as Map<String, dynamic>)
        : null,
  );

  static LeaderDetail detail(Map<String, dynamic> j) => LeaderDetail(
    entry: entry(j['entry'] as Map<String, dynamic>),
    board: LeaderBoard.fromWire(j['board'] as String?),
    progress: ((j['progress'] as num?) ?? 0).toDouble().clamp(0, 1),
    achievements: [
      for (final a in j['achievements'] as List<dynamic>? ?? const [])
        LeaderAchievement(
          titleEn: (a as Map<String, dynamic>)['title_en'] as String? ?? '',
          titleAr: a['title_ar'] as String? ?? '',
          date:
              DateTime.tryParse(a['date'] as String? ?? '') ??
              DateTime.fromMillisecondsSinceEpoch(0),
        ),
    ],
  );
}
