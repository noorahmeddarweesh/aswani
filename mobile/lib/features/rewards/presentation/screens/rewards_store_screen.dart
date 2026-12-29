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
import '../../../../shared/widgets/state_views.dart';
import '../../domain/entities/rewards.dart';
import '../../rewards_routes.dart';
import '../viewmodels/rewards_view_models.dart';
import '../widgets/rewards_widgets.dart';
import '../../../../shared/widgets/motion.dart';

class RewardsStoreScreen extends ConsumerStatefulWidget {
  const RewardsStoreScreen({super.key});

  @override
  ConsumerState<RewardsStoreScreen> createState() => _RewardsStoreScreenState();
}

class _RewardsStoreScreenState extends ConsumerState<RewardsStoreScreen> {
  RewardCategory? _category;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final summary = ref.watch(rewardsSummaryProvider);
    final catalog = ref.watch(rewardsCatalogProvider((_category, 1, 20)));
    return Scaffold(
      appBar: const RewardsTopBar(),
      body: SafeArea(
        top: false,
        child: MaxWidthBox(
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(rewardsSummaryProvider);
              ref.invalidate(rewardsCatalogProvider((_category, 1, 20)));
              await Future.wait([
                ref.read(rewardsSummaryProvider.future),
                ref.read(rewardsCatalogProvider((_category, 1, 20)).future),
              ]);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.lg,
                AppSpacing.screen,
                AppSpacing.xxl,
              ),
              children: staggered([
                Text(
                  l10n.rewardsEyebrow,
                  style: context.text.labelLarge?.copyWith(
                    color: context.palette.link,
                    letterSpacing: 2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.rewardsHeadline,
                  style: context.text.displaySmall?.copyWith(
                    color: context.palette.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                switch (summary) {
                  AsyncData(:final value) => Container(
                    constraints: const BoxConstraints(minHeight: 118),
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: context.palette.link,
                      borderRadius: AppRadii.xlAll,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          LucideIcons.coins,
                          color: context.palette.accentGoldOnDark,
                          size: 34,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.rewardsSyenuCoins,
                                style: context.text.bodyMedium?.copyWith(
                                  color: context.colors.onPrimary,
                                ),
                              ),
                              Text(
                                '${value.coins}',
                                style: context.text.displayMedium?.copyWith(
                                  color: context.colors.onPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (value.isDemoBalance)
                          Text(
                            l10n.rewardsDemoBalance,
                            style: context.text.bodySmall?.copyWith(
                              color: context.colors.onPrimary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  AsyncError(:final error) => ErrorState(
                    message: l10n.errorFor(
                      error is Failure ? error.code : ErrorCodes.unknown,
                    ),
                    onRetry: () => ref.invalidate(rewardsSummaryProvider),
                  ),
                  _ => const SkeletonBox(height: 118),
                },
                const SizedBox(height: AppSpacing.md),
                Material(
                  color: context.colors.surface,
                  borderRadius: AppRadii.xlAll,
                  child: InkWell(
                    borderRadius: AppRadii.xlAll,
                    onTap: () => context.push(RewardsRoutes.mine),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 74),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: AppRadii.xlAll,
                        border: Border.all(color: context.palette.border),
                      ),
                      child: Row(
                        children: [
                          Icon(LucideIcons.gift, color: context.palette.ink),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              l10n.rewardsMyRedeemed,
                              style: context.text.titleSmall?.copyWith(
                                color: context.palette.ink,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            '${switch (summary) {
                              AsyncData(:final value) => value.redeemedCount,
                              _ => 0,
                            }}',
                            style: context.text.titleMedium?.copyWith(
                              color: context.palette.ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _CategoryChip(
                        label: l10n.rewardsCategoryAll,
                        selected: _category == null,
                        onTap: () => setState(() => _category = null),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      _CategoryChip(
                        label: l10n.rewardsCategoryFood,
                        selected: _category == RewardCategory.food,
                        onTap: () =>
                            setState(() => _category = RewardCategory.food),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      _CategoryChip(
                        label: l10n.rewardsCategoryExperiences,
                        selected: _category == RewardCategory.experiences,
                        onTap: () => setState(
                          () => _category = RewardCategory.experiences,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      _CategoryChip(
                        label: l10n.rewardsCategoryStays,
                        selected: _category == RewardCategory.stays,
                        onTap: () =>
                            setState(() => _category = RewardCategory.stays),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      _CategoryChip(
                        label: l10n.rewardsCategoryLocal,
                        selected: _category == RewardCategory.localBusinesses,
                        onTap: () => setState(
                          () => _category = RewardCategory.localBusinesses,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                switch (catalog) {
                  AsyncData(:final value) when value.data.isEmpty => EmptyState(
                    message: l10n.rewardsEmpty,
                    icon: LucideIcons.gift,
                  ),
                  AsyncData(:final value) => GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: AppSpacing.md,
                          crossAxisSpacing: AppSpacing.md,
                          childAspectRatio: 0.68,
                        ),
                    itemCount: value.data.length,
                    itemBuilder: (_, index) {
                      final reward = value.data[index];
                      return _RewardCard(reward: reward);
                    },
                  ),
                  AsyncError(:final error) => ErrorState(
                    message: l10n.errorFor(
                      error is Failure ? error.code : ErrorCodes.unknown,
                    ),
                    onRetry: () => ref.invalidate(
                      rewardsCatalogProvider((_category, 1, 20)),
                    ),
                  ),
                  _ => const Column(
                    children: [
                      Row(
                        children: [
                          Expanded(child: SkeletonBox(height: 220)),
                          SizedBox(width: AppSpacing.md),
                          Expanded(child: SkeletonBox(height: 220)),
                        ],
                      ),
                    ],
                  ),
                },
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: AppRadii.pillAll,
    child: Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: selected ? context.palette.link : context.colors.surface,
        borderRadius: AppRadii.pillAll,
        border: Border.all(
          color: selected ? context.palette.link : context.palette.border,
        ),
      ),
      child: Text(
        label,
        style: context.text.bodySmall?.copyWith(
          color: selected ? context.colors.onPrimary : context.palette.ink,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
    ),
  );
}

class _RewardCard extends StatelessWidget {
  const _RewardCard({required this.reward});

  final Reward reward;

  @override
  Widget build(BuildContext context) {
    final languageCode = Localizations.localeOf(context).languageCode;
    return PressableScale(
      child: Material(
        color: context.colors.surface,
        borderRadius: AppRadii.xlAll,
        child: InkWell(
          borderRadius: AppRadii.xlAll,
          onTap: () => context.push(RewardsRoutes.detail(reward.id)),
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: AppRadii.xlAll,
              border: Border.all(color: context.palette.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: 1.25,
                  child: AppImage(
                    reward.image,
                    fit: BoxFit.cover,
                    borderRadius: BorderRadius.zero,
                    semanticLabel: reward.title(languageCode),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (reward.isDemo)
                          Text(
                            context.l10n.rewardsDemoOffer,
                            style: context.text.labelSmall?.copyWith(
                              color: context.palette.accentGold,
                              letterSpacing: 1,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        const SizedBox(height: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            reward.title(languageCode),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.titleSmall?.copyWith(
                              color: context.palette.ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            Icon(
                              LucideIcons.coins,
                              size: 18,
                              color: context.palette.accentGold,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                context.l10n.rewardsCoinCost(reward.costCoins),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.text.bodySmall?.copyWith(
                                  color: context.palette.ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
