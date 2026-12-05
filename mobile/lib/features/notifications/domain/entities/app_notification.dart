/// What a notification is about. The API sends it as a snake_case string;
/// a type this app version does not know becomes [other].
enum NotificationType {
  contribution('contribution'),
  placeReport('place_report'),
  community('community'),
  guideRequest('guide_request'),
  challenge('challenge'),
  quiz('quiz'),
  reward('reward'),
  ranking('ranking'),
  achievement('achievement'),
  team('team'),
  hiddenGem('hidden_gem'),
  other('other');

  const NotificationType(this.wire);

  final String wire;

  static NotificationType fromWire(String? value) => values.firstWhere(
    (t) => t.wire == value,
    orElse: () => NotificationType.other,
  );
}

/// One notification, in both languages.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.titleEn,
    required this.titleAr,
    required this.bodyEn,
    required this.bodyAr,
    required this.createdAt,
    required this.isRead,
    this.refId,
  });

  final String id;
  final NotificationType type;
  final String titleEn;
  final String titleAr;
  final String bodyEn;
  final String bodyAr;
  final DateTime createdAt;
  final bool isRead;

  /// The thing it is about (a post id, a contribution id), when any.
  final String? refId;

  String title(String lang) =>
      lang == 'ar' && titleAr.isNotEmpty ? titleAr : titleEn;
  String body(String lang) =>
      lang == 'ar' && bodyAr.isNotEmpty ? bodyAr : bodyEn;

  AppNotification read() => AppNotification(
    id: id,
    type: type,
    titleEn: titleEn,
    titleAr: titleAr,
    bodyEn: bodyEn,
    bodyAr: bodyAr,
    createdAt: createdAt,
    isRead: true,
    refId: refId,
  );
}
