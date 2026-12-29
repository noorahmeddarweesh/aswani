import 'app_exception.dart';

/// Error codes shared by the whole app. Feature-specific codes come from the
/// API contract; network-level ones are produced by the app itself.
abstract final class ErrorCodes {
  static const googleExisting = 'GOOGLE_EXISTING';
  static const googleUnavailable = 'GOOGLE_UNAVAILABLE';
  static const String validation = 'VALIDATION_ERROR';
  static const String invalidCredentials = 'INVALID_CREDENTIALS';
  static const String emailAlreadyExists = 'EMAIL_ALREADY_EXISTS';
  static const String userNotFound = 'USER_NOT_FOUND';
  static const String invalidCode = 'INVALID_CODE';
  static const String unauthorized = 'UNAUTHORIZED';
  static const String placeNotFound = 'PLACE_NOT_FOUND';
  static const String tooManyRequests = 'TOO_MANY_REQUESTS';
  static const String aiUnavailable = 'AI_UNAVAILABLE';
  static const String itineraryNotFound = 'ITINERARY_NOT_FOUND';
  static const String stopAlreadyInPlan = 'STOP_ALREADY_IN_PLAN';
  static const String noAlternativeAvailable = 'NO_ALTERNATIVE_AVAILABLE';
  static const String aiTimeout = 'AI_TIMEOUT';
  static const String conversationNotFound = 'CONVERSATION_NOT_FOUND';

  // Sprint 2 (contract v0.2)
  static const String guideNotFound = 'GUIDE_NOT_FOUND';
  static const String dateInPast = 'DATE_IN_PAST';
  static const String alreadyApplied = 'ALREADY_APPLIED';
  static const String postNotFound = 'POST_NOT_FOUND';
  static const String commentNotFound = 'COMMENT_NOT_FOUND';
  static const String storyNotFound = 'STORY_NOT_FOUND';
  static const String forbidden = 'FORBIDDEN';
  static const String tooManyPhotos = 'TOO_MANY_PHOTOS';
  static const String fileTooLarge = 'FILE_TOO_LARGE';
  static const String unsupportedFileType = 'UNSUPPORTED_FILE_TYPE';
  static const String invalidCurrentPassword = 'INVALID_CURRENT_PASSWORD';
  static const String deletionAlreadyRequested = 'DELETION_ALREADY_REQUESTED';
  static const String contributionNotFound = 'CONTRIBUTION_NOT_FOUND';

  // Sprint 3 (contract v0.4 proposal)
  static const String notificationNotFound = 'NOTIFICATION_NOT_FOUND';
  static const String quizNotFound = 'QUIZ_NOT_FOUND';
  static const String challengeNotFound = 'CHALLENGE_NOT_FOUND';
  static const String challengeExpired = 'CHALLENGE_EXPIRED';
  static const String challengeNotStarted = 'CHALLENGE_NOT_STARTED';
  static const String challengeNotCompleted = 'CHALLENGE_NOT_COMPLETED';
  static const String challengeAlreadyDone = 'CHALLENGE_ALREADY_DONE';
  static const String alreadyClaimed = 'ALREADY_CLAIMED';
  static const String stampNotFound = 'STAMP_NOT_FOUND';
  static const String alreadyCollected = 'ALREADY_COLLECTED';
  static const String gemNotFound = 'GEM_NOT_FOUND';
  static const String noMoreClues = 'NO_MORE_CLUES';
  static const String cluesNotRevealed = 'CLUES_NOT_REVEALED';
  static const String gemNotRevealed = 'GEM_NOT_REVEALED';
  static const String alreadyDiscovered = 'ALREADY_DISCOVERED';
  static const String memoryNotFound = 'MEMORY_NOT_FOUND';
  static const String leaderNotFound = 'LEADER_NOT_FOUND';
  static const String teamNotFound = 'TEAM_NOT_FOUND';
  static const String teamLimitReached = 'TEAM_LIMIT_REACHED';
  static const String alreadyMember = 'ALREADY_MEMBER';
  static const String teamPrivate = 'TEAM_PRIVATE';
  static const String notTeamLeader = 'NOT_TEAM_LEADER';
  static const String questNotFound = 'QUEST_NOT_FOUND';
  static const String questAlreadyActive = 'QUEST_ALREADY_ACTIVE';
  static const String questAlreadyCompleted = 'QUEST_ALREADY_COMPLETED';
  static const String noActiveQuest = 'NO_ACTIVE_QUEST';
  static const String simulationDisabled = 'SIMULATION_DISABLED';
  static const String insufficientCoins = 'INSUFFICIENT_COINS';
  static const String rewardUnavailable = 'REWARD_UNAVAILABLE';
  static const String rewardNotFound = 'REWARD_NOT_FOUND';
  static const String redemptionNotActive = 'REDEMPTION_NOT_ACTIVE';
  static const String redemptionNotFound = 'REDEMPTION_NOT_FOUND';
  static const String noConnection = 'NO_CONNECTION';
  static const String timeout = 'TIMEOUT';
  static const String serverError = 'SERVER_ERROR';
  static const String unknown = 'UNKNOWN';
}

/// What the UI receives when something goes wrong. The screen turns [code]
/// into a localised message; it never shows a raw server message.
class Failure {
  const Failure(this.code, {this.fieldErrors = const {}});

  factory Failure.fromException(AppException e) =>
      Failure(e.code, fieldErrors: e.details);

  static const Failure unknown = Failure(ErrorCodes.unknown);

  final String code;

  /// Field name -> error code, shown under the matching form field.
  final Map<String, String> fieldErrors;

  @override
  bool operator ==(Object other) => other is Failure && other.code == code;

  @override
  int get hashCode => code.hashCode;

  @override
  String toString() => 'Failure($code)';
}
