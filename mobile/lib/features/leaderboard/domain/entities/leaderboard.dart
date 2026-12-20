String _pick(String lang, String en, String ar) =>
    lang == 'ar' && ar.isNotEmpty ? ar : en;

/// Who is ranked. XP (explorers, teams) and Reputation Points
/// (contributors) are never mixed.
enum LeaderBoard {
  explorers('explorers'),
  contributors('contributors'),
  teams('teams');

  const LeaderBoard(this.wire);
  final String wire;

  static LeaderBoard fromWire(String? value) => values.firstWhere(
    (b) => b.wire == value,
    orElse: () => LeaderBoard.explorers,
  );
}

enum LeaderPeriod {
  weekly('weekly'),
  monthly('monthly'),
  allTime('all_time');

  const LeaderPeriod(this.wire);
  final String wire;

  static LeaderPeriod fromWire(String? value) => values.firstWhere(
    (p) => p.wire == value,
    orElse: () => LeaderPeriod.weekly,
  );
}

class LeaderEntry {
  const LeaderEntry({
    required this.id,
    required this.rank,
    required this.name,
    required this.value,
    this.avatar,
    this.explorerRank,
    this.isMe = false,
  });

  final String id;

  /// Place on the board, from 1.
  final int rank;
  final String name;
  final String? avatar;

  /// XP, Reputation Points or team XP, by board.
  final int value;

  /// Explorer Rank (explorers board only).
  final int? explorerRank;

  /// The signed-in user (or their team).
  final bool isMe;
}

class Leaderboard {
  const Leaderboard({
    required this.board,
    required this.period,
    required this.entries,
    this.me,
  });

  final LeaderBoard board;
  final LeaderPeriod period;

  /// Top of the board, best first.
  final List<LeaderEntry> entries;

  /// The user's own row when it is not among [entries].
  final LeaderEntry? me;
}

class LeaderAchievement {
  const LeaderAchievement({
    required this.titleEn,
    required this.titleAr,
    required this.date,
  });

  final String titleEn;
  final String titleAr;
  final DateTime date;

  String title(String lang) => _pick(lang, titleEn, titleAr);
}

/// One row opened: progress to the next level and the latest achievements.
class LeaderDetail {
  const LeaderDetail({
    required this.entry,
    required this.board,
    required this.progress,
    required this.achievements,
  });

  final LeaderEntry entry;
  final LeaderBoard board;

  /// Toward the next level, 0 to 1.
  final double progress;
  final List<LeaderAchievement> achievements;
}
