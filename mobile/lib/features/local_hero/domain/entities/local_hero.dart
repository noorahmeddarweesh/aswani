String _pick(String lang, String en, String ar) =>
    lang == 'ar' && ar.isNotEmpty ? ar : en;

/// A reputation level ("Local Expert" at 250 points).
class HeroMilestone {
  const HeroMilestone({
    required this.id,
    required this.titleEn,
    required this.titleAr,
    required this.points,
  });

  final String id;
  final String titleEn;
  final String titleAr;

  /// Reputation Points needed.
  final int points;

  String title(String lang) => _pick(lang, titleEn, titleAr);
}

/// The user's community journey: Reputation Points come only from
/// contributions that were reviewed and accepted.
class LocalHero {
  const LocalHero({
    required this.points,
    required this.acceptedContributions,
    required this.helpfulPhotoSets,
    required this.milestones,
  });

  final int points;
  final int acceptedContributions;
  final int helpfulPhotoSets;

  /// Lowest first.
  final List<HeroMilestone> milestones;

  /// The highest level reached (the first one has 0 points).
  HeroMilestone? get current =>
      milestones.where((m) => m.points <= points).lastOrNull;

  /// The next level, or null at the top.
  HeroMilestone? get next =>
      milestones.where((m) => m.points > points).firstOrNull;

  int get toNext => next == null ? 0 : next!.points - points;

  /// Between the current level and the next, 0 to 1.
  double get progress {
    final n = next;
    if (n == null) return 1;
    final from = current?.points ?? 0;
    return ((points - from) / (n.points - from)).clamp(0, 1);
  }

  bool reached(HeroMilestone m) => points >= m.points;
}
