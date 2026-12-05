import '../../../../core/network/upload.dart';

/// Challenge endpoints (contract v0.4 proposal, Challenges). Returns the
/// JSON `data` objects; the repository maps them.
abstract interface class ChallengesDataSource {
  /// GET /api/challenges -> today's and this week's challenges
  Future<List<Map<String, dynamic>>> getChallenges();

  /// GET /api/challenges/{id}
  Future<Map<String, dynamic>> getChallenge(String id);

  /// POST /api/challenges/{id}/start
  Future<Map<String, dynamic>> start(String id);

  /// POST /api/challenges/{id}/progress
  /// JSON `{ place_id }` or `{ text }`; a photo goes as multipart `photo`.
  Future<Map<String, dynamic>> logProgress(
    String id, {
    String? placeId,
    String? text,
    UploadFile? photo,
  });

  /// POST /api/challenges/{id}/claim -> `{ challenge, xp_awarded }`
  Future<Map<String, dynamic>> claim(String id);
}
