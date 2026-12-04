import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/location/check_in.dart';
import '../../../../core/responsive/window_size.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/utils/dates.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../../shared/widgets/check_in_card.dart';
import '../../../../shared/widgets/circle_icon_button.dart';
import '../../../../shared/widgets/eyebrow.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../domain/entities/hidden_gem.dart';
import '../../hidden_gems_routes.dart';
import '../viewmodels/hidden_gems_view_models.dart';
import '../widgets/gem_widgets.dart';

/// One gem: the teaser while hunting, the place once revealed.
class GemScreen extends ConsumerWidget {
  const GemScreen({super.key, required this.gemId});

  final String gemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final async = ref.watch(gemProvider(gemId));
    return switch (async) {
      AsyncData(:final value) when value.destination != null => Scaffold(
        body: _Destination(gem: value, destination: value.destination!),
      ),
      AsyncData(:final value) => Scaffold(
        appBar: const AppTopBar(),
        body: _Teaser(gem: value),
      ),
      AsyncError(:final error) => Scaffold(
        appBar: const AppTopBar(),
        body: ErrorState(
          message: l10n.errorFor(
            error is Failure ? error.code : ErrorCodes.unknown,
          ),
          onRetry: () => ref.invalidate(gemProvider(gemId)),
        ),
      ),
      _ => const Scaffold(
        appBar: AppTopBar(),
        body: Padding(
          padding: AppSpacing.screenPadding,
          child: Column(
            children: [
              SkeletonBox(height: 140, width: 140),
              SizedBox(height: AppSpacing.lg),
              SkeletonBox(height: 80),
            ],
          ),
        ),
      ),
    };
  }
}

/// "A destination waiting to be found".
class _Teaser extends StatelessWidget {
  const _Teaser({required this.gem});

  final HiddenGem gem;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    return SafeArea(
      top: false,
      child: MaxWidthBox(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen,
            0,
            AppSpacing.screen,
            AppSpacing.xxl,
          ),
          children: [
            Text(
              l10n.gemIntroTitle,
              textAlign: TextAlign.center,
              style: context.text.headlineLarge,
            ),
            const SizedBox(height: AppSpacing.xxl),
            Center(
              child: CompassMedallion(
                revealed: gem.revealedCount,
                total: gem.clueCount,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              gem.teaserTitle(lang),
              textAlign: TextAlign.center,
              style: context.text.headlineLarge,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(gem.teaserBody(lang), style: context.text.bodyLarge),
            const SizedBox(height: AppSpacing.xl),
            PrimaryButton(
              label: l10n.gemFollow,
              onPressed: () => context.push(HiddenGemsRoutes.clues(gem.id)),
            ),
          ],
        ),
      ),
    );
  }
}

/// The revealed place: story, area, requirements and the check-in.
class _Destination extends ConsumerWidget {
  const _Destination({required this.gem, required this.destination});

  final HiddenGem gem;
  final GemDestination destination;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final palette = context.palette;
    final lang = Localizations.localeOf(context).languageCode;
    final d = destination;
    final vm = ref.read(gemProvider(gem.id).notifier);

    Future<String?> checkIn(CheckInProof proof) async {
      final error = await vm.checkIn(proof);
      if (error == null && context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(l10n.gemJustDiscovered(vm.lastAward ?? gem.xp)),
            ),
          );
      }
      return error;
    }

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 300,
          pinned: true,
          automaticallyImplyLeading: false,
          backgroundColor: context.colors.surface,
          leading: Padding(
            padding: const EdgeInsets.all(AppSpacing.xs),
            child: CircleIconButton(
              icon: context.isRtl
                  ? LucideIcons.chevronRight
                  : LucideIcons.chevronLeft,
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () => context.pop(),
            ),
          ),
          flexibleSpace: FlexibleSpaceBar(
            background: Stack(
              fit: StackFit.expand,
              children: [
                AppImage(gem.image, semanticLabel: d.name(lang)),
                PositionedDirectional(
                  end: AppSpacing.md,
                  bottom: AppSpacing.md,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xxs,
                    ),
                    decoration: BoxDecoration(
                      color: context.colors.surface,
                      borderRadius: AppRadii.pillAll,
                    ),
                    child: Text(l10n.gemBadge, style: context.text.labelMedium),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: MaxWidthBox(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.lg,
                AppSpacing.screen,
                AppSpacing.xxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Eyebrow(
                    '${d.kind(lang).toUpperCase()} • '
                    '${gemDifficultyLabel(l10n, d.difficulty)}',
                    color: palette.accentGold,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(d.name(lang), style: context.text.headlineLarge),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      Icon(
                        LucideIcons.mapPin,
                        size: 18,
                        color: palette.textSecondary,
                      ),
                      const SizedBox(width: AppSpacing.xxs),
                      Expanded(
                        child: Text(
                          d.area(lang),
                          style: context.text.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(l10n.gemStory, style: context.text.titleLarge),
                  const SizedBox(height: AppSpacing.xs),
                  Text(d.story(lang), style: context.text.bodyLarge),
                  if (d.highlights.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        for (final (i, h) in d.highlights.indexed) ...[
                          if (i > 0) const SizedBox(width: AppSpacing.xs),
                          Expanded(child: _HighlightTile(highlight: h)),
                        ],
                      ],
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  AreaPreview(label: d.mapLabel(lang)),
                  const SizedBox(height: AppSpacing.lg),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: palette.surfaceMuted,
                      borderRadius: AppRadii.xlAll,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.gemRequirementsTitle,
                          style: context.text.titleSmall,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          l10n.gemRequirements(gem.clueCount),
                          style: context.text.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(
                        AppSpacing.buttonHeight,
                      ),
                      backgroundColor: palette.surfaceMuted,
                      foregroundColor: context.colors.primary,
                    ),
                    onPressed: () =>
                        context.push(HiddenGemsRoutes.clues(gem.id)),
                    child: Text(l10n.gemViewClues),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (gem.status == GemStatus.discovered)
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: palette.successTint,
                        borderRadius: AppRadii.xlAll,
                      ),
                      child: Row(
                        children: [
                          Icon(LucideIcons.circleCheck, color: palette.success),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.gemDiscoveredTitle,
                                  style: context.text.titleSmall,
                                ),
                                if (gem.discoveredAt case final at?)
                                  Text(
                                    l10n.gemDiscoveredBody(
                                      formatDay(context, at),
                                    ),
                                    style: context.text.bodySmall,
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    CheckInCard(area: d.checkInArea, onConfirm: checkIn),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HighlightTile extends StatelessWidget {
  const _HighlightTile({required this.highlight});

  final GemHighlight highlight;

  @override
  Widget build(BuildContext context) {
    final (icon, label) = gemHighlight(context.l10n, highlight);
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.md,
        horizontal: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: context.palette.surfaceMuted,
        borderRadius: AppRadii.lgAll,
      ),
      child: Column(
        children: [
          Icon(icon, color: context.palette.link),
          const SizedBox(height: AppSpacing.xs),
          Text(
            label,
            textAlign: TextAlign.center,
            style: context.text.labelMedium?.copyWith(
              color: context.palette.ink,
            ),
          ),
        ],
      ),
    );
  }
}
