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
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../rewards_routes.dart';
import '../viewmodels/rewards_view_models.dart';
import '../widgets/rewards_widgets.dart';
import '../../../../shared/widgets/motion.dart';

class RewardDetailScreen extends ConsumerWidget {
  const RewardDetailScreen({super.key, required this.rewardId});

  final String rewardId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(rewardDetailProvider(rewardId));
    return Scaffold(
      appBar: const RewardsTopBar(),
      body: SafeArea(
        top: false,
        child: MaxWidthBox(
          child: switch (detail) {
            AsyncData(:final value) => RefreshIndicator(
              onRefresh: () =>
                  ref.refresh(rewardDetailProvider(rewardId).future),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.lg,
                  AppSpacing.screen,
                  AppSpacing.xxl,
                ),
                children: staggered([
                  SizedBox(
                    height: 260,
                    child: AppImage(
                      value.image,
                      fit: BoxFit.cover,
                      borderRadius: AppRadii.xlAll,
                      semanticLabel: value.title(
                        Localizations.localeOf(context).languageCode,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    context.l10n.rewardsDetailEyebrow(
                      value
                          .provider(
                            Localizations.localeOf(context).languageCode,
                          )
                          .toUpperCase(),
                    ),
                    style: context.text.labelLarge?.copyWith(
                      color: context.palette.link,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    value.title(Localizations.localeOf(context).languageCode),
                    style: context.text.headlineMedium?.copyWith(
                      color: context.palette.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    value.description(
                      Localizations.localeOf(context).languageCode,
                    ),
                    style: context.text.bodyLarge?.copyWith(
                      color: context.palette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Container(
                    constraints: const BoxConstraints(minHeight: 110),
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
                        Text(
                          '${value.costCoins}',
                          style: context.text.displaySmall?.copyWith(
                            color: context.colors.onPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Text(
                          context.l10n.rewardsSyenuCoins,
                          style: context.text.bodyMedium?.copyWith(
                            color: context.colors.onPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    context.l10n.rewardsTermsHeading,
                    style: context.text.titleLarge?.copyWith(
                      color: context.palette.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    value.terms(Localizations.localeOf(context).languageCode),
                    style: context.text.bodyMedium?.copyWith(
                      color: context.palette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  PrimaryButton(
                    label: context.l10n.rewardsRedeemAction,
                    onPressed: value.isAvailable
                        ? () => context.push(RewardsRoutes.review(rewardId))
                        : null,
                  ),
                ]),
              ),
            ),
            AsyncError(:final error) => ErrorState(
              message: context.l10n.errorFor(
                error is Failure ? error.code : ErrorCodes.unknown,
              ),
              onRetry: () => ref.invalidate(rewardDetailProvider(rewardId)),
            ),
            _ => const Padding(
              padding: EdgeInsets.all(AppSpacing.screen),
              child: Column(
                children: [
                  SkeletonBox(height: 240),
                  SizedBox(height: AppSpacing.lg),
                  SkeletonBox(height: 56),
                  SizedBox(height: AppSpacing.md),
                  SkeletonBox(height: 100),
                ],
              ),
            ),
          },
        ),
      ),
    );
  }
}
