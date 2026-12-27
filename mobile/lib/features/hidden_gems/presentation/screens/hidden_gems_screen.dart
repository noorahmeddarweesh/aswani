import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/responsive/window_size.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../../shared/widgets/eyebrow.dart';
import '../../../../shared/widgets/icon_choice_strip.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../../shared/widgets/user_avatar.dart';
import '../../domain/entities/hidden_gem.dart';
import '../../hidden_gems_routes.dart';
import '../viewmodels/hidden_gems_view_models.dart';
import '../widgets/gem_widgets.dart';

/// "Discover the hidden side of Aswan": the featured gem, progress, kinds
/// and nearby gems.
class HiddenGemsScreen extends ConsumerStatefulWidget {
  const HiddenGemsScreen({super.key});

  @override
  ConsumerState<HiddenGemsScreen> createState() => _HiddenGemsScreenState();
}

class _HiddenGemsScreenState extends ConsumerState<HiddenGemsScreen> {
  GemCategory? _category;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final async = ref.watch(gemsHubProvider);
    return Scaffold(
      appBar: AppTopBar(title: l10n.gemsTitle),
      body: SafeArea(
        top: false,
        child: MaxWidthBox(
          child: switch (async) {
            AsyncData(:final value) => RefreshIndicator(
              onRefresh: () => ref.refresh(gemsHubProvider.future),
              child: _body(context, value),
            ),
            AsyncError(:final error) => ErrorState(
              message: l10n.errorFor(
                error is Failure ? error.code : ErrorCodes.unknown,
              ),
              onRetry: () => ref.invalidate(gemsHubProvider),
            ),
            _ => const Padding(
              padding: AppSpacing.screenPadding,
              child: Column(
                children: [
                  SkeletonBox(height: 320),
                  SizedBox(height: AppSpacing.lg),
                  SkeletonBox(height: 56),
                  SizedBox(height: AppSpacing.lg),
                  SkeletonBox(height: 104),
                ],
              ),
            ),
          },
        ),
      ),
    );
  }

  Widget _body(BuildContext context, GemsHub hub) {
    final l10n = context.l10n;
    final palette = context.palette;
    final lang = Localizations.localeOf(context).languageCode;
    final shown = [
      for (final g in hub.gems)
        if (_category == null || g.gem.category == _category) g,
    ];
    final percent = (hub.progress * 100).round();

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.xs,
        AppSpacing.screen,
        AppSpacing.xxl,
      ),
      children: [
        if (hub.featured case final f?) _Hero(featured: f),
        const SizedBox(height: AppSpacing.lg),
        Semantics(
          label:
              '${l10n.gemsProgress}: '
              '${l10n.gemsProgressCount(hub.discovered, hub.total)}',
          excludeSemantics: true,
          child: Column(
            children: [
              Row(
                children: [
                  Icon(LucideIcons.sparkles, color: palette.accentGold),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.gemsProgress, style: context.text.titleSmall),
                        Text(
                          l10n.gemsProgressCount(hub.discovered, hub.total),
                          style: context.text.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    l10n.passportPercent(percent),
                    style: context.text.headlineMedium?.copyWith(
                      color: palette.link,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              ClipRRect(
                borderRadius: AppRadii.pillAll,
                child: LinearProgressIndicator(
                  value: hub.progress,
                  minHeight: 6,
                  backgroundColor: palette.surfaceMuted,
                  color: palette.accentGold,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        IconChoiceStrip<GemCategory?>(
          outlined: false,
          choices: [
            for (final c in GemCategory.values)
              IconChoice(c, gemCategoryIcon(c), gemCategoryLabel(l10n, c)),
          ],
          selected: _category,
          // Tapping the selected kind again shows every gem.
          onSelected: (c) =>
              setState(() => _category = c == _category ? null : c),
        ),
        const SizedBox(height: AppSpacing.xl),
        SectionHeader(
          title: l10n.gemsNearby,
          actionLabel: l10n.gemsSeeAll,
          onAction: () => context.push(HiddenGemsRoutes.all),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (shown.isEmpty)
          EmptyState(message: l10n.gemsEmpty, icon: LucideIcons.sparkles)
        else
          // A Row in a sideways scroll view is as tall as its tallest card,
          // so long titles and large text never overflow.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, g) in shown.indexed) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.md),
                  GemCard(
                    key: ValueKey(g.gem.id),
                    summary: g,
                    width: 264,
                    onTap: () => context.push(HiddenGemsRoutes.gem(g.gem.id)),
                  ),
                ],
              ],
            ),
          ),
        if (hub.tip case final tip?) ...[
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: palette.surfaceMuted,
              borderRadius: AppRadii.xlAll,
            ),
            child: Row(
              children: [
                UserAvatar(
                  name: tip.authorName,
                  imageUrl: tip.authorAvatar,
                  size: 48,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.gemsTipTitle, style: context.text.titleSmall),
                      Text(tip.text(lang), style: context.text.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.featured});

  final GemSummary featured;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final onPhoto = context.palette.onBrandSurface;
    final g = featured.gem;
    const shape = BorderRadiusDirectional.only(
      topStart: Radius.circular(72),
      topEnd: Radius.circular(AppRadii.xl),
      bottomStart: Radius.circular(AppRadii.xl),
      bottomEnd: Radius.circular(AppRadii.xl),
    );
    return ClipRRect(
      borderRadius: shape.resolve(Directionality.of(context)),
      child: SizedBox(
        height: 380,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AppImage(g.image),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    context.colors.primary.withValues(alpha: 0.0),
                    context.colors.primary.withValues(alpha: 0.85),
                  ],
                  stops: const [0.35, 1],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Eyebrow(
                    l10n.gemsFeatured(g.tag(lang).toUpperCase()),
                    color: context.palette.accentGold,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l10n.gemsHeadline,
                    style: context.text.headlineLarge?.copyWith(color: onPhoto),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l10n.gemsSubtitle,
                    style: context.text.bodyMedium?.copyWith(
                      color: onPhoto.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(
                        AppSpacing.buttonHeight,
                      ),
                      backgroundColor: context.colors.surface.withValues(
                        alpha: 0.94,
                      ),
                      foregroundColor: context.colors.primary,
                    ),
                    onPressed: () => context.push(HiddenGemsRoutes.gem(g.id)),
                    icon: const Icon(LucideIcons.compass),
                    label: Text(l10n.gemsStart),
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
