import '../../domain/entities/app_notification.dart';

/// JSON shape of one notification (snake_case), and its mapping.
class NotificationDto {
  const NotificationDto(this.json);

  final Map<String, dynamic> json;

  AppNotification toEntity() => AppNotification(
    id: json['id'] as String,
    type: NotificationType.fromWire(json['type'] as String?),
    titleEn: json['title_en'] as String? ?? '',
    titleAr: json['title_ar'] as String? ?? '',
    bodyEn: json['body_en'] as String? ?? '',
    bodyAr: json['body_ar'] as String? ?? '',
    createdAt:
        DateTime.tryParse(json['created_at'] as String? ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    isRead: json['is_read'] as bool? ?? false,
    refId: json['ref_id'] as String?,
  );
}
