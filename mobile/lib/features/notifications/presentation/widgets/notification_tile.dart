import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../domain/entities/app_notification.dart';
import '../viewmodels/notifications_view_model.dart';

/// "1 hour ago", "Yesterday", "3 days ago", then the date.
String notificationTime(AppLocalizations l10n, DateTime time, {DateTime? now}) {
  final current = now ?? DateTime.now();
  final diff = current.difference(time.toLocal());
  switch (dayOf(time, now: current)) {
    case NotificationDay.today:
      if (diff.inMinutes < 1) return l10n.timeNow;
      if (diff.inHours < 1) return l10n.notificationsMinutesAgo(diff.inMinutes);
      return l10n.notificationsHoursAgo(diff.inHours);
    case NotificationDay.yesterday:
      return l10n.notificationsYesterday;
    case NotificationDay.earlier:
      final t = time.toLocal();
      final days = DateTime(
        current.year,
        current.month,
        current.day,
      ).difference(DateTime(t.year, t.month, t.day)).inDays;
      if (days < 7) return l10n.notificationsDaysAgo(days);
      return '${t.day}/${t.month}/${t.year}';
  }
}

IconData notificationIcon(NotificationType type) => switch (type) {
  NotificationType.contribution => LucideIcons.shieldCheck,
  NotificationType.placeReport => LucideIcons.fileText,
  NotificationType.community => LucideIcons.messageCircle,
  NotificationType.guideRequest => LucideIcons.calendarDays,
  NotificationType.challenge => LucideIcons.target,
  NotificationType.quiz => LucideIcons.compass,
  NotificationType.reward => LucideIcons.gift,
  NotificationType.ranking => LucideIcons.trophy,
  NotificationType.achievement => LucideIcons.award,
  NotificationType.team => LucideIcons.users,
  NotificationType.hiddenGem => LucideIcons.sparkles,
  NotificationType.other => LucideIcons.bell,
};

/// One row. Unread rows sit on a tinted card with a dot at the end.
class NotificationTile extends StatelessWidget {
  const NotificationTile({
    super.key,
    required this.notification,
    required this.onTap,
  });

  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final lang = Localizations.localeOf(context).languageCode;
    final unread = !notification.isRead;
    final time = notificationTime(l10n, notification.createdAt);
    final title = notification.title(lang);
    final body = notification.body(lang);

    return Semantics(
      button: true,
      label: [
        if (unread) l10n.notificationsUnread,
        title,
        body,
        time,
      ].join(', '),
      excludeSemantics: true,
      child: Material(
        color: unread ? palette.selectedTint : context.colors.surface,
        borderRadius: AppRadii.lgAll,
        child: InkWell(
          borderRadius: AppRadii.lgAll,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              borderRadius: AppRadii.lgAll,
              border: Border.all(
                color: unread ? palette.selectedBorder : palette.border,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: unread
                        ? context.colors.surface
                        : palette.surfaceMuted,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    notificationIcon(notification.type),
                    size: 18,
                    color: palette.link,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: context.text.titleSmall?.copyWith(
                          fontWeight: unread
                              ? FontWeight.w700
                              : FontWeight.w600,
                          color: palette.ink,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(body, style: context.text.bodySmall),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        time,
                        style: context.text.labelSmall?.copyWith(
                          color: palette.textTertiary,
                          letterSpacing: 0,
                        ),
                      ),
                    ],
                  ),
                ),
                if (unread) ...[
                  const SizedBox(width: AppSpacing.xs),
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xxs),
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: palette.link,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
