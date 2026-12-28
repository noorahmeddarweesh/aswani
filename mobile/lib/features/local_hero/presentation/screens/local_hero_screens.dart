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
import '../../../../shared/utils/share.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../../shared/widgets/eyebrow.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../../shared/widgets/user_avatar.dart';
import '../../../contributions/contributions_routes.dart';
import '../../domain/entities/local_hero.dart';
import '../../local_hero_providers.dart';
import '../../local_hero_routes.dart';

/// The page frame every Local Hero screen shares.
class _Page extends StatelessWidget {
  const _Page({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppTopBar(title: title),
    body: SafeArea(
      top: false,
      child: MaxWidthBox(
        child: ListView(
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
  );
}

/// Loads the journey, then builds [ready] (error and loading states shared).
class _Journey extends ConsumerWidget {
  const _Journey({required this.title, required this.ready});

  final String title;
  final List<Widget> Function(BuildContext, LocalHero) ready;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return switch (ref.watch(localHeroProvider)) {
      AsyncData(:final value) => _Page(
        title: title,
        children: ready(context, value),
      ),
      AsyncError(:final error) => Scaffold(
        appBar: AppTopBar(title: title),
        body: ErrorState(
          message: l10n.errorFor(
            error is Failure ? error.code : ErrorCodes.unknown,
          ),
          onRetry: () => ref.invalidate(localHeroProvider),
        ),
      ),
      _ => _Page(
        title: title,
        children: const [
          SkeletonBox(height: 160),
          SizedBox(height: AppSpacing.md),
          SkeletonBox(height: 96),
        ],
      ),
    };
  }
}

/// A gold-edged note ("Reputation Points come after review…").
class _GoldNote extends StatelessWidget {
  const _GoldNote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      color: context.palette.accentGold.withValues(alpha: 0.10),
      borderRadius: AppRadii.lgAll,
      border: BorderDirectional(
        end: BorderSide(color: context.palette.accentGold, width: 3),
      ),
    ),
    child: Text(text, style: context.text.bodySmall),
  );
}

/// "Become a local hero.": what counts, and the way to the journey.
class LocalHeroScreen extends StatelessWidget {
  const LocalHeroScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final onPhoto = context.palette.onBrandSurface;
    final criteria = [
      l10n.heroCriteriaInfo,
      l10n.heroCriteriaPhotos,
      l10n.heroCriteriaCorrections,
      l10n.heroCriteriaAuthentic,
    ];
    return _Page(
      title: l10n.heroTitle,
      children: [
        ClipRRect(
          borderRadius: AppRadii.xlAll,
          child: SizedBox(
            height: 300,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const AppImage(AppImages.nubianVillage),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        context.colors.primary.withValues(alpha: 0),
                        context.colors.primary.withValues(alpha: 0.8),
                      ],
                      stops: const [0.4, 1],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Eyebrow(l10n.heroEyebrow, color: palette.accentGold),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        l10n.heroHeadline,
                        style: context.text.headlineLarge?.copyWith(
                          color: onPhoto,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(l10n.heroIntro, style: context.text.bodyLarge),
        const SizedBox(height: AppSpacing.lg),
        PrimaryButton(
          label: l10n.heroJourney,
          onPressed: () => context.push(LocalHeroRoutes.journey),
        ),
        const SizedBox(height: AppSpacing.lg),
        for (final c in criteria)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                borderRadius: AppRadii.xlAll,
                border: Border.all(color: palette.border),
              ),
              child: Row(
                children: [
                  Icon(LucideIcons.shieldCheck, color: context.colors.primary),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c, style: context.text.titleSmall),
                        const SizedBox(height: 2),
                        Text(
                          l10n.heroCriteriaRule,
                          style: context.text.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
        _GoldNote(l10n.heroNote),
      ],
    );
  }
}

/// "My community journey": points, what was accepted, and where next.
class HeroJourneyScreen extends ConsumerWidget {
  const HeroJourneyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final palette = context.palette;
    final lang = Localizations.localeOf(context).languageCode;
    final session = ref.watch(sessionProvider);
    final onBrand = context.colors.onPrimary;
    return _Journey(
      title: l10n.heroTitle,
      ready: (context, h) => [
        Center(
          child: UserAvatar(
            name: session?.displayName ?? '',
            imageUrl: session?.avatarUrl,
            size: 104,
            ring: true,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          session?.displayName ?? '',
          textAlign: TextAlign.center,
          style: context.text.headlineLarge,
        ),
        Text(
          h.current?.title(lang) ?? l10n.heroContributor,
          textAlign: TextAlign.center,
          style: context.text.bodySmall,
        ),
        const SizedBox(height: AppSpacing.lg),
        Semantics(
          label:
              '${h.points} ${l10n.leaderReputation}'
              '${h.next == null ? '' : ', ${l10n.heroToNext(h.toNext, h.next!.title(lang))}'}',
          excludeSemantics: true,
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: context.colors.primary,
              borderRadius: AppRadii.xlAll,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Icon(LucideIcons.shieldCheck, color: onBrand),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '${h.points}',
                  style: context.text.displaySmall?.copyWith(
                    color: onBrand,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  l10n.leaderReputation,
                  style: context.text.titleSmall?.copyWith(color: onBrand),
                ),
                const SizedBox(height: AppSpacing.md),
                ClipRRect(
                  borderRadius: AppRadii.pillAll,
                  child: LinearProgressIndicator(
                    value: h.progress,
                    minHeight: 6,
                    backgroundColor: onBrand.withValues(alpha: 0.85),
                    color: palette.accentGold,
                  ),
                ),
                if (h.next case final next?) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      l10n.heroToNext(h.toNext, next.title(lang)),
                      style: context.text.bodySmall?.copyWith(
                        color: onBrand.withValues(alpha: 0.85),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
          decoration: BoxDecoration(
            color: palette.surfaceMuted,
            borderRadius: AppRadii.xlAll,
          ),
          child: IntrinsicHeight(
            child: Row(
              children: [
                _Stat(h.acceptedContributions, l10n.heroAccepted),
                VerticalDivider(color: palette.divider),
                _Stat(h.helpfulPhotoSets, l10n.heroPhotoSets),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _LinkRow(
          label: l10n.heroMilestones,
          onTap: () => context.push(LocalHeroRoutes.milestones),
        ),
        _LinkRow(
          label: l10n.heroMyContributions,
          onTap: () => context.push(ContributeRoutes.mine),
        ),
        _LinkRow(
          label: l10n.heroExpert,
          onTap: () => context.push(LocalHeroRoutes.expert),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label);

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      container: true,
      label: '$label: $value',
      excludeSemantics: true,
      child: Column(
        children: [
          Text(
            '$value',
            style: context.text.headlineMedium?.copyWith(
              color: context.palette.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            label,
            textAlign: TextAlign.center,
            style: context.text.bodySmall,
          ),
        ],
      ),
    ),
  );
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: Material(
      color: context.colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.xlAll,
        side: BorderSide(color: context.palette.border),
      ),
      child: ListTile(
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.xlAll),
        leading: Icon(LucideIcons.award, color: context.colors.primary),
        title: Text(label, style: context.text.titleSmall),
        trailing: Icon(
          context.isRtl ? LucideIcons.chevronLeft : LucideIcons.chevronRight,
        ),
        onTap: onTap,
      ),
    ),
  );
}

/// Reputation progress: the points toward the next level, every level
/// (reached ones ticked) and the way to the contribution history.
class HeroMilestonesScreen extends StatelessWidget {
  const HeroMilestonesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final lang = Localizations.localeOf(context).languageCode;
    final onBrand = context.colors.onPrimary;
    return _Journey(
      title: l10n.heroTitle,
      ready: (context, h) {
        // The card counts toward the next level ("85 / 250"); at the top
        // level it shows the points against that level.
        final target = h.next?.points ?? h.current?.points ?? h.points;
        return [
          Text(l10n.heroMilestonesHeadline, style: context.text.headlineLarge),
          const SizedBox(height: AppSpacing.lg),
          Semantics(
            label:
                '${l10n.heroMilestones}: '
                '${l10n.heroExpertProgress(h.points.clamp(0, target), target)}',
            excludeSemantics: true,
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: context.colors.primary,
                borderRadius: AppRadii.xlAll,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${h.points} / $target',
                    style: context.text.displaySmall?.copyWith(
                      color: onBrand,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    l10n.leaderReputation,
                    style: context.text.titleSmall?.copyWith(color: onBrand),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ClipRRect(
                    borderRadius: AppRadii.pillAll,
                    child: LinearProgressIndicator(
                      value: target == 0 ? 1 : (h.points / target).clamp(0, 1),
                      minHeight: 6,
                      backgroundColor: onBrand.withValues(alpha: 0.85),
                      color: palette.accentGold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          for (final m in h.milestones)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Semantics(
                label:
                    '${m.title(lang)}, ${l10n.heroRepPoints(m.points)}'
                    '${h.reached(m) ? '' : ', ${l10n.heroLevelLocked}'}',
                excludeSemantics: true,
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: m.id == h.current?.id
                        ? palette.selectedTint
                        : context.colors.surface,
                    borderRadius: AppRadii.xlAll,
                    border: Border.all(
                      color: m.id == h.current?.id
                          ? palette.selectedBorder
                          : palette.border,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: palette.surfaceMuted,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          h.reached(m) ? LucideIcons.check : LucideIcons.lock,
                          size: 20,
                          color: h.reached(m)
                              ? palette.link
                              : palette.textTertiary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(m.title(lang), style: context.text.titleSmall),
                            Text(
                              l10n.heroRepPoints(m.points),
                              style: context.text.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          PrimaryButton(
            label: l10n.heroHistory,
            onPressed: () => context.push(ContributeRoutes.mine),
          ),
        ];
      },
    );
  }
}

/// The Local Expert milestone: how far along the user is, a way to keep
/// contributing and a way to share the progress.
class LocalExpertScreen extends StatelessWidget {
  const LocalExpertScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final lang = Localizations.localeOf(context).languageCode;
    return _Journey(
      title: l10n.heroTitle,
      ready: (context, h) {
        final expert = h.milestones
            .where((m) => m.id == 'local_expert')
            .firstOrNull;
        final target = expert?.points ?? 250;
        final done = h.points >= target;
        return [
          const SizedBox(height: AppSpacing.lg),
          Center(
            child: Container(
              width: 136,
              height: 136,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: palette.accentGold.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: palette.accentGold.withValues(
                    alpha: done ? 0.35 : 0.16,
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: palette.accentGold.withValues(alpha: 0.45),
                  ),
                ),
                // The medal shows before it is earned too, as a preview.
                child: Icon(
                  LucideIcons.medal,
                  size: 44,
                  color: palette.accentGold,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Center(child: Eyebrow('SYENU', color: palette.accentGold)),
          const SizedBox(height: AppSpacing.xs),
          Text(
            expert?.title(lang) ?? l10n.heroExpert,
            textAlign: TextAlign.center,
            style: context.text.headlineLarge,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            done
                ? l10n.heroExpertUnlocked(target)
                : l10n.heroExpertLocked(h.points.clamp(0, target), target),
            textAlign: TextAlign.center,
            style: context.text.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(
            label: l10n.heroKeepContributing,
            onPressed: () => context.push(ContributeRoutes.start),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: palette.border),
              backgroundColor: palette.surfaceMuted,
              foregroundColor: palette.ink,
            ),
            onPressed: () => shareText(l10n.heroShareText(h.points)),
            child: Text(l10n.heroShareProgress),
          ),
        ];
      },
    );
  }
}
