import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/responsive/window_size.dart';
import '../../../../core/router/app_routes.dart';
import '../../../contributions/contributions_routes.dart';
import '../../../chatbot/chatbot_routes.dart';
import '../../../culture/culture_routes.dart';
import '../../../notifications/notifications_routes.dart';
import '../../../notifications/presentation/viewmodels/notifications_view_model.dart';
import '../../../places/domain/entities/place.dart';
import '../../../places/places_routes.dart';
import '../../../profile/profile_routes.dart';
import '../../../../core/session/session_controller.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/app_shell.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/brand_logo.dart';
import '../../../../shared/widgets/circle_icon_button.dart';
import '../../../../shared/widgets/user_avatar.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/state_views.dart';
import '../viewmodels/home_view_model.dart';
import '../widgets/home_cards.dart';
import '../../../../shared/widgets/motion.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  void _comingSoon(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.l10n.comingSoonTitle)));
  }

  /// "Report a place": pick the place, then the report steps (Places).
  /// Done there comes back here.
  Future<void> _reportPlace(BuildContext context, List<Place> places) async {
    if (places.isEmpty) {
      _comingSoon(context);
      return;
    }
    final lang = Localizations.localeOf(context).languageCode;
    final id = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.7,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen,
            0,
            AppSpacing.screen,
            AppSpacing.lg,
          ),
          children: [
            Text(
              context.l10n.homeReportPickTitle,
              style: context.text.titleLarge,
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              context.l10n.homeReportPickBody,
              style: context.text.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final p in places)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: SizedBox.square(
                  dimension: 48,
                  child: AppImage(
                    p.imagePath,
                    placeName: p.nameEn,
                    placeId: p.id,
                    borderRadius: AppRadii.mdAll,
                  ),
                ),
                title: Text(p.name(lang)),
                subtitle: Text(p.city(lang)),
                onTap: () => Navigator.of(context).pop(p.id),
              ),
          ],
        ),
      ),
    );
    if (id != null && context.mounted) {
      unawaited(context.push(PlacesRoutes.report(id)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final session = ref.watch(sessionProvider);
    final name = session?.displayName ?? '';
    final avatar = session?.avatarUrl;
    final curated = ref.watch(homeViewModelProvider);
    final greeting = switch (dayPartOf(DateTime.now())) {
      DayPart.morning => l10n.homeGreetingMorning(name),
      DayPart.afternoon => l10n.homeGreetingAfternoon(name),
      DayPart.evening => l10n.homeGreetingEvening(name),
    };

    final categories = [
      (LucideIcons.landmark, l10n.categoryPlaces, AppRoutes.explore),
      (LucideIcons.palette, l10n.categoryCulture, AppRoutes.culture),
      (LucideIcons.heart, l10n.categoryFood, AppRoutes.explore),
      (LucideIcons.sparkles, l10n.categoryLocal, AppRoutes.explore),
      (LucideIcons.mapPin, l10n.categoryServices, AppRoutes.explore),
    ];

    return Scaffold(
      body: SafeArea(
        child: MaxWidthBox(
          child: RefreshIndicator(
            onRefresh: () => ref.refresh(homeViewModelProvider.future),
            child: ListView(
              padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
              children: staggered([
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screen,
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const BrandLogo(size: 44),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              greeting,
                              style: context.text.titleLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Icon(
                                  LucideIcons.mapPin,
                                  size: 14,
                                  color: context.palette.textSecondary,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    l10n.homeLocation,
                                    overflow: TextOverflow.ellipsis,
                                    style: context.text.bodyMedium,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      _Bell(
                        count:
                            ref.watch(unreadNotificationsProvider).value ?? 0,
                        onPressed: () async {
                          await context.push(NotificationsRoutes.list);
                          ref.invalidate(unreadNotificationsProvider);
                        },
                      ),
                      const SizedBox(width: AppSpacing.xxs),
                      Tooltip(
                        message: l10n.profileTitle,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => context.go(ProfileRoutes.profile),
                          child: UserAvatar(
                            name: name,
                            imageUrl: avatar,
                            size: 44,
                            ring: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screen,
                    0,
                    AppSpacing.screen,
                    AppSpacing.md,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _Shortcut(
                          icon: LucideIcons.landmark,
                          label: l10n.navCulture,
                          onTap: () => context.push(AppRoutes.culture),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: _Shortcut(
                          icon: LucideIcons.map,
                          label: l10n.navGuides,
                          onTap: () => context.push(AppRoutes.guides),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: AppSpacing.screenPadding,
                  child: HomeHeroCard(
                    onSearch: () => context.go(AppRoutes.explore),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Padding(
                  padding: AppSpacing.screenPadding,
                  child: SmartSyenuHomeCard(
                    onTap: () => context.push(ChatbotRoutes.landing),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Padding(
                  padding: AppSpacing.screenPadding,
                  child: SectionHeader(
                    title: l10n.homeExplore,
                    actionLabel: l10n.seeAll,
                    onAction: () => context.go(AppRoutes.explore),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                SizedBox(
                  height: 104,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    itemCount: categories.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(width: AppSpacing.xs),
                    itemBuilder: (context, i) {
                      final (icon, label, route) = categories.elementAt(i);
                      return CategoryTile(
                        icon: icon,
                        label: label,
                        highlighted: i == 0,
                        onTap: () => route == AppRoutes.culture
                            ? context.push(route)
                            : context.go(route),
                      );
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Padding(
                  padding: AppSpacing.screenPadding,
                  child: SectionHeader(
                    title: l10n.homeCurated,
                    actionLabel: l10n.seeAll,
                    onAction: () => context.go(AppRoutes.explore),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                SizedBox(
                  height: 214,
                  child: switch (curated) {
                    AsyncData(:final value) => ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: AppSpacing.screenPadding,
                      itemCount: value.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(width: AppSpacing.md),
                      itemBuilder: (context, i) {
                        final place = value.elementAt(i);
                        return CuratedPlaceCard(
                          place: place,
                          onTap: () =>
                              context.push(PlacesRoutes.place(place.id)),
                          onBookmark: () => ref
                              .read(homeViewModelProvider.notifier)
                              .toggleBookmark(place.id),
                        );
                      },
                    ),
                    AsyncError() => ErrorState(
                      message: l10n.errorUnknown,
                      onRetry: () => ref.invalidate(homeViewModelProvider),
                    ),
                    _ => ListView(
                      scrollDirection: Axis.horizontal,
                      padding: AppSpacing.screenPadding,
                      children: const [
                        SkeletonBox(width: 220, height: 142),
                        SizedBox(width: AppSpacing.md),
                        SkeletonBox(width: 220, height: 142),
                      ],
                    ),
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                Padding(
                  padding: AppSpacing.screenPadding,
                  child: StoryCard(
                    onTap: () => context.push(CultureRoutes.story('s_homes')),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Padding(
                  padding: AppSpacing.screenPadding,
                  child: SectionHeader(
                    title: l10n.homeGuides,
                    actionLabel: l10n.seeAll,
                    onAction: () => context.push(AppRoutes.guides),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Padding(
                  padding: AppSpacing.screenPadding,
                  child: GuideCard(onTap: () => context.push(AppRoutes.guides)),
                ),
                const SizedBox(height: AppSpacing.xl),
                Padding(
                  padding: AppSpacing.screenPadding,
                  child: ExplorePlayCard(
                    onStart: () =>
                        ref.read(discoveryMenuOpenProvider.notifier).toggle(),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Padding(
                  padding: AppSpacing.screenPadding,
                  child: ContributeCard(
                    onAddActivity: () => context.push(ContributeRoutes.start),
                    onReportPlace: () =>
                        _reportPlace(context, curated.value ?? const <Place>[]),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Culture and Local guides: no longer tabs, so they open from here.
class _Shortcut extends StatelessWidget {
  const _Shortcut({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: context.colors.primary,
        backgroundColor: context.palette.surfaceMuted,
        side: BorderSide(color: context.palette.border),
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        textStyle: context.text.bodyMedium,
      ),
      onPressed: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: AppSpacing.xs),
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}

/// The bell with the unread count on a gold dot (hidden at zero).
class _Bell extends StatelessWidget {
  const _Bell({required this.count, required this.onPressed});

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        CircleIconButton(
          icon: LucideIcons.bell,
          tooltip: context.l10n.notificationsBell(count),
          onPressed: onPressed,
        ),
        if (count > 0)
          PositionedDirectional(
            top: 2,
            end: 2,
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: Container(
                  constraints: const BoxConstraints(minWidth: 18),
                  height: 18,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: context.palette.accentGold,
                    borderRadius: AppRadii.pillAll,
                    border: Border.all(
                      color: context.colors.surface,
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    count > 99 ? '99+' : '$count',
                    style: context.text.labelSmall?.copyWith(
                      color: context.colors.primary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0,
                      height: 1,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
