import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/responsive/window_size.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../../shared/widgets/confirm_sheet.dart';
import '../../../../shared/widgets/motion.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../challenges/challenges_routes.dart';
import '../../../community/community_routes.dart';
import '../../../contributions/contributions_routes.dart';
import '../../../gamification/gamification_routes.dart';
import '../../../hidden_gems/hidden_gems_routes.dart';
import '../../../leaderboard/leaderboard_routes.dart';
import '../../../local_guides/guides_routes.dart';
import '../../../passport/passport_routes.dart';
import '../../../places/places_routes.dart';
import '../../domain/entities/app_notification.dart';
import '../viewmodels/notifications_view_model.dart';
import '../widgets/notification_tile.dart';

/// Where a notification leads, or null when it only informs.
String? notificationTarget(AppNotification n) => switch (n.type) {
  NotificationType.contribution => ContributeRoutes.mine,
  NotificationType.placeReport => PlacesRoutes.myReports,
  NotificationType.community =>
    n.refId == null ? null : CommunityRoutes.post(n.refId!),
  NotificationType.guideRequest => GuidesRoutes.requests,
  NotificationType.challenge =>
    n.refId == null
        ? ChallengesRoutes.list
        : ChallengesRoutes.challenge(n.refId!),
  NotificationType.quiz => DiscoveryItem.quiz.route,
  NotificationType.reward => DiscoveryItem.rewards.route,
  NotificationType.ranking => LeaderboardRoutes.board,
  NotificationType.achievement => PassportRoutes.achievements,
  NotificationType.team => DiscoveryItem.team.route,
  NotificationType.hiddenGem =>
    n.refId == null ? HiddenGemsRoutes.hub : HiddenGemsRoutes.gem(n.refId!),
  NotificationType.other => null,
};

/// "A little closer to every update.": Today, Yesterday, Earlier.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 400) {
        ref.read(notificationsProvider.notifier).loadMore();
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _show(String code) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.l10n.errorFor(code))));
  }

  Future<void> _open(AppNotification n) async {
    Haptics.selection();
    final target = notificationTarget(n);
    final vm = ref.read(notificationsProvider.notifier);
    if (target != null) unawaited(context.push(target));
    final error = await vm.markRead(n.id);
    if (error != null && mounted) _show(error);
  }

  Future<void> _markAll() async {
    final error = await ref.read(notificationsProvider.notifier).markAllRead();
    if (error != null && mounted) _show(error);
  }

  Future<void> _clear() async {
    final l10n = context.l10n;
    final ok = await showConfirmSheet(
      context,
      title: l10n.notificationsClearTitle,
      message: l10n.notificationsClearBody,
      confirmLabel: l10n.notificationsClearConfirm,
      icon: LucideIcons.trash2,
      destructive: true,
    );
    if (!ok || !mounted) return;
    final error = await ref.read(notificationsProvider.notifier).clearAll();
    if (error != null && mounted) _show(error);
  }

  String _dayLabel(NotificationDay day) => switch (day) {
    NotificationDay.today => context.l10n.notificationsToday,
    NotificationDay.yesterday => context.l10n.notificationsYesterday,
    NotificationDay.earlier => context.l10n.notificationsEarlier,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final async = ref.watch(notificationsProvider);
    final items = async.value?.items ?? const <AppNotification>[];
    final unread = items.where((n) => !n.isRead).length;

    final header = Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  l10n.notificationsHeadline,
                  style: context.text.headlineLarge,
                ),
              ),
              Semantics(
                label: l10n.notificationsUnreadCount(unread),
                excludeSemantics: true,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: AppSpacing.sm,
                    top: AppSpacing.xs,
                  ),
                  child: Text(
                    '$unread',
                    style: context.text.titleLarge?.copyWith(
                      color: context.palette.link,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (items.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      backgroundColor: context.palette.surfaceMuted,
                      foregroundColor: context.colors.primary,
                      disabledForegroundColor: context.colors.primary,
                      side: BorderSide(color: context.palette.border),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadii.lgAll,
                      ),
                    ),
                    onPressed: unread == 0 ? null : _markAll,
                    child: Text(l10n.notificationsMarkAll),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      foregroundColor: context.colors.primary,
                    ),
                    onPressed: _clear,
                    child: Text(l10n.notificationsClear),
                  ),
                ),
              ],
            ),
            if (unread == 0) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: context.palette.accentGold.withValues(alpha: 0.10),
                  borderRadius: AppRadii.lgAll,
                  border: BorderDirectional(
                    end: BorderSide(
                      color: context.palette.accentGold,
                      width: 3,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(LucideIcons.check, color: context.palette.ink),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        l10n.notificationsAllRead,
                        style: context.text.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );

    final List<Widget> children = switch (async) {
      AsyncData(:final value) when value.items.isEmpty => [
        header,
        EmptyState(message: l10n.notificationsEmpty, icon: LucideIcons.bellOff),
      ],
      AsyncData(:final value) => [
        header,
        for (final (day, group) in groupByDay(value.items)) ...[
          Padding(
            padding: const EdgeInsets.only(
              top: AppSpacing.sm,
              bottom: AppSpacing.xs,
            ),
            child: Semantics(
              header: true,
              child: Text(_dayLabel(day), style: context.text.titleMedium),
            ),
          ),
          for (final n in group)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: NotificationTile(
                key: ValueKey(n.id),
                notification: n,
                onTap: () => _open(n),
              ),
            ),
        ],
        if (value.hasMore)
          const Padding(
            padding: EdgeInsets.all(AppSpacing.md),
            child: Center(child: CircularProgressIndicator()),
          ),
      ],
      AsyncError(:final error) => [
        header,
        ErrorState(
          message: l10n.errorFor(
            error is Failure ? error.code : ErrorCodes.unknown,
          ),
          onRetry: () => ref.invalidate(notificationsProvider),
        ),
      ],
      _ => [
        header,
        for (var i = 0; i < 5; i++)
          const Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.xs),
            child: SkeletonBox(height: 88),
          ),
      ],
    };

    return Scaffold(
      appBar: AppTopBar(title: l10n.notifications),
      body: SafeArea(
        top: false,
        child: MaxWidthBox(
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(unreadNotificationsProvider);
              return ref.refresh(notificationsProvider.future);
            },
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.xs,
                AppSpacing.screen,
                AppSpacing.xxl,
              ),
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}
