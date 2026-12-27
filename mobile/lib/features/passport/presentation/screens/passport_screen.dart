import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/assets/app_images.dart';
import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/responsive/window_size.dart';
import '../../../../core/session/session_controller.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../../shared/widgets/circle_icon_button.dart';
import '../../../../shared/widgets/dashed_border.dart';
import '../../../../shared/widgets/eyebrow.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../../shared/widgets/user_avatar.dart';
import '../../domain/entities/passport.dart';
import '../../passport_routes.dart';
import '../viewmodels/passport_view_models.dart';
import '../widgets/passport_widgets.dart';

/// "+" > SYENU Passport: rank, counts and the latest stamps.
class PassportScreen extends ConsumerWidget {
  const PassportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final async = ref.watch(passportSummaryProvider);

    return Scaffold(
      appBar: AppTopBar(
        title: l10n.passportTitle,
        trailing: CircleIconButton(
          icon: LucideIcons.trophy,
          tooltip: l10n.passportAchievements,
          onPressed: () => context.push(PassportRoutes.achievements),
        ),
      ),
      body: SafeArea(
        top: false,
        child: MaxWidthBox(
          child: switch (async) {
            AsyncData(:final value) => RefreshIndicator(
              onRefresh: () => ref.refresh(passportSummaryProvider.future),
              child: _Body(summary: value),
            ),
            AsyncError(:final error) => ErrorState(
              message: l10n.errorFor(
                error is Failure ? error.code : ErrorCodes.unknown,
              ),
              onRetry: () => ref.invalidate(passportSummaryProvider),
            ),
            _ => const Padding(
              padding: AppSpacing.screenPadding,
              child: Column(
                children: [
                  SkeletonBox(height: 300),
                  SizedBox(height: AppSpacing.lg),
                  SkeletonBox(height: 72),
                  SizedBox(height: AppSpacing.lg),
                  SkeletonBox(height: 120),
                ],
              ),
            ),
          },
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.summary});

  final PassportSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final s = summary;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.xs,
        AppSpacing.screen,
        AppSpacing.xxl,
      ),
      children: [
        _PassportCard(summary: s),
        const SizedBox(height: AppSpacing.lg),
        _Counts(summary: s),
        const SizedBox(height: AppSpacing.lg),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: palette.selectedTint,
            borderRadius: AppRadii.xlAll,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(LucideIcons.compass, color: palette.link),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.passportNote, style: context.text.bodySmall),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.passportXpRank(s.xp, s.rank),
                      style: context.text.labelLarge?.copyWith(
                        color: palette.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        SectionHeader(
          title: l10n.passportRecent,
          actionLabel: l10n.passportViewAll,
          onAction: () => context.push(PassportRoutes.collection()),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (s.recent.isEmpty)
          DashedBorder(
            color: palette.link.withValues(alpha: 0.5),
            radius: AppRadii.xl,
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.xl),
              decoration: BoxDecoration(
                color: palette.selectedTint,
                borderRadius: AppRadii.xlAll,
              ),
              child: Column(
                children: [
                  Icon(LucideIcons.award, color: palette.link, size: 32),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    l10n.passportEmptyTitle,
                    textAlign: TextAlign.center,
                    style: context.text.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l10n.passportEmptyBody,
                    textAlign: TextAlign.center,
                    style: context.text.bodyMedium,
                  ),
                ],
              ),
            ),
          )
        else
          for (final stamp in s.recent)
            RecentStampTile(
              stamp: stamp,
              onTap: () => context.push(PassportRoutes.stamp(stamp.id)),
            ),
        const SizedBox(height: AppSpacing.lg),
        PrimaryButton(
          label: l10n.passportExplore,
          onPressed: () => context.push(PassportRoutes.collection()),
        ),
      ],
    );
  }
}

/// The navy passport cover over the Nile photo.
class _PassportCard extends ConsumerWidget {
  const _PassportCard({required this.summary});

  final PassportSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final palette = context.palette;
    final onPhoto = context.palette.onBrandSurface;
    final lang = Localizations.localeOf(context).languageCode;
    final session = ref.watch(sessionProvider);
    final percent = (summary.progress * 100).round();
    const shape = BorderRadiusDirectional.only(
      topStart: Radius.circular(AppRadii.xl),
      topEnd: Radius.circular(AppRadii.xl),
      bottomStart: Radius.circular(AppRadii.xl),
      bottomEnd: Radius.circular(72),
    );

    return ClipRRect(
      borderRadius: shape.resolve(Directionality.of(context)),
      child: SizedBox(
        height: 340,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const AppImage(AppImages.homeHero),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    palette.link.withValues(alpha: 0.75),
                    context.colors.primary.withValues(alpha: 0.35),
                    context.colors.primary.withValues(alpha: 0.9),
                  ],
                ),
              ),
            ),
            Padding(
              // The bottom-end corner is cut in a wide curve: the progress
              // bar stays well above it and clear of the edge.
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.xl,
                AppSpacing.xxl + AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: onPhoto.withValues(alpha: 0.15),
                          borderRadius: AppRadii.lgAll,
                        ),
                        child: Icon(
                          LucideIcons.landmark,
                          color: palette.accentGold,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Eyebrow(
                              l10n.passportEyebrow,
                              color: onPhoto.withValues(alpha: 0.85),
                            ),
                            Text(
                              'SYENU',
                              style: context.text.displaySmall?.copyWith(
                                color: onPhoto,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      UserAvatar(
                        name: session?.displayName ?? '',
                        imageUrl: session?.avatarUrl,
                        size: 56,
                        ring: true,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Eyebrow(
                              l10n.passportTagline,
                              color: palette.highlight,
                            ),
                            Text(
                              session?.displayName ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.text.titleLarge?.copyWith(
                                color: onPhoto,
                              ),
                            ),
                            Text(
                              l10n.passportRankLine(
                                summary.rankTitle(lang),
                                summary.rank,
                              ),
                              style: context.text.bodySmall?.copyWith(
                                color: onPhoto.withValues(alpha: 0.8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Semantics(
                    label: l10n.passportProgress,
                    value: l10n.passportPercent(percent),
                    excludeSemantics: true,
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Eyebrow(
                                l10n.passportProgress,
                                color: palette.highlight,
                              ),
                            ),
                            Text(
                              l10n.passportPercent(percent),
                              style: context.text.titleSmall?.copyWith(
                                color: palette.accentGold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        ClipRRect(
                          borderRadius: AppRadii.pillAll,
                          child: LinearProgressIndicator(
                            value: summary.progress,
                            minHeight: 5,
                            backgroundColor: onPhoto.withValues(alpha: 0.25),
                            color: palette.accentGold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Counts extends StatelessWidget {
  const _Counts({required this.summary});

  final PassportSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget cell(IconData icon, int n, String label) => Expanded(
      child: Semantics(
        label: '$label: $n',
        excludeSemantics: true,
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: context.palette.link, size: 20),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  '$n',
                  style: context.text.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: context.palette.ink,
                  ),
                ),
              ],
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: context.text.bodySmall,
            ),
          ],
        ),
      ),
    );
    final divider = SizedBox(
      height: 48,
      child: VerticalDivider(color: context.palette.divider),
    );
    return IntrinsicHeight(
      child: Row(
        children: [
          cell(LucideIcons.award, summary.stamps, l10n.passportStamps),
          divider,
          cell(LucideIcons.mapPin, summary.visited, l10n.passportVisited),
          divider,
          cell(
            LucideIcons.trophy,
            summary.achievements,
            l10n.passportAchievements,
          ),
        ],
      ),
    );
  }
}
