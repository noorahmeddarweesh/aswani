import '../../../../core/network/upload.dart';

String _pick(String lang, String en, String ar) =>
    lang == 'ar' && ar.isNotEmpty ? ar : en;

enum ChallengePeriod {
  daily,
  weekly;

  static ChallengePeriod fromWire(String? v) => v == 'weekly' ? weekly : daily;
}

/// What the user does to make progress. A type this app version does not
/// know becomes [other]: it shows, but cannot be logged from the app.
enum ChallengeAction {
  visit,
  photo,
  review,
  other;

  static ChallengeAction fromWire(String? v) =>
      values.firstWhere((a) => a.name == v, orElse: () => other);
}

enum ChallengeStatus {
  notStarted('not_started'),
  inProgress('in_progress'),
  completed('completed'),
  claimed('claimed'),
  expired('expired');

  const ChallengeStatus(this.wire);

  final String wire;

  static ChallengeStatus fromWire(String? v) => values.firstWhere(
    (s) => s.wire == v,
    orElse: () => ChallengeStatus.notStarted,
  );
}

/// A place a visit challenge suggests.
class ChallengePlace {
  const ChallengePlace({
    required this.id,
    required this.nameEn,
    required this.nameAr,
  });

  final String id;
  final String nameEn;
  final String nameAr;

  String name(String lang) => _pick(lang, nameEn, nameAr);
}

class Challenge {
  const Challenge({
    required this.id,
    required this.period,
    required this.action,
    required this.titleEn,
    required this.titleAr,
    required this.descriptionEn,
    required this.descriptionAr,
    required this.xp,
    required this.target,
    required this.progress,
    required this.status,
    required this.endsAt,
    this.places = const [],
  });

  final String id;
  final ChallengePeriod period;
  final ChallengeAction action;
  final String titleEn;
  final String titleAr;
  final String descriptionEn;
  final String descriptionAr;
  final int xp;

  /// How many times the action must be logged.
  final int target;
  final int progress;
  final ChallengeStatus status;
  final DateTime endsAt;

  /// For visit challenges: the places to choose from.
  final List<ChallengePlace> places;

  String title(String lang) => _pick(lang, titleEn, titleAr);
  String description(String lang) => _pick(lang, descriptionEn, descriptionAr);

  bool get isDone =>
      status == ChallengeStatus.completed || status == ChallengeStatus.claimed;
}

/// Proof that the action was done.
sealed class ChallengeProof {
  const ChallengeProof();
}

class VisitProof extends ChallengeProof {
  const VisitProof(this.placeId);
  final String placeId;
}

class PhotoProof extends ChallengeProof {
  const PhotoProof(this.photo);
  final UploadFile photo;
}

class ReviewProof extends ChallengeProof {
  const ReviewProof(this.text);
  final String text;
}

/// Review length rules (contract v0.4).
abstract final class ReviewRules {
  static const int min = 20;
  static const int max = 500;
}

/// Why a proof cannot be sent (a contract error code), or null.
String? checkProof(Challenge challenge, ChallengeProof? proof) {
  return switch ((challenge.action, proof)) {
    (ChallengeAction.review, ReviewProof(:final text))
        when text.trim().length < ReviewRules.min =>
      'TOO_SHORT',
    (ChallengeAction.review, ReviewProof(:final text))
        when text.trim().length > ReviewRules.max =>
      'TOO_LONG',
    (ChallengeAction.review, ReviewProof()) => null,
    (ChallengeAction.photo, PhotoProof(:final photo)) => checkUpload(photo),
    (ChallengeAction.visit, VisitProof(:final placeId))
        when challenge.places.any((p) => p.id == placeId) =>
      null,
    (ChallengeAction.visit, VisitProof()) => 'INVALID',
    _ => 'REQUIRED',
  };
}

/// What claiming a reward returns.
class ChallengeClaim {
  const ChallengeClaim({required this.challenge, required this.xpAwarded});

  final Challenge challenge;
  final int xpAwarded;
}
