import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/responsive/window_size.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../domain/entities/rewards.dart';
import '../../rewards_routes.dart';
import '../widgets/rewards_widgets.dart';
import '../../../../shared/widgets/motion.dart';

class RewardReadyScreen extends StatelessWidget {
  const RewardReadyScreen({super.key, this.extra});

  final Object? extra;

  @override
  Widget build(BuildContext context) {
    final result = extra is RewardRedemptionResult
        ? extra! as RewardRedemptionResult
        : null;
    final redemption = result?.redemption;
    final languageCode = Localizations.localeOf(context).languageCode;
    return Scaffold(
      appBar: const RewardsTopBar(),
      body: SafeArea(
        top: false,
        child: MaxWidthBox(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.xxl,
              AppSpacing.screen,
              AppSpacing.xxl,
            ),
            children: staggered([
              Center(
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: context.palette.surfaceMuted,
                    border: Border.all(color: context.palette.border, width: 2),
                  ),
                  child: Icon(
                    LucideIcons.gift,
                    size: 64,
                    color: context.palette.accentGold,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                context.l10n.rewardsReadyEyebrow,
                textAlign: TextAlign.center,
                style: context.text.labelLarge?.copyWith(
                  color: context.palette.accentGold,
                  letterSpacing: 4,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                context.l10n.rewardsReadyHeadline,
                textAlign: TextAlign.center,
                style: context.text.headlineMedium?.copyWith(
                  color: context.palette.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                redemption?.title(languageCode) ?? '',
                textAlign: TextAlign.center,
                style: context.text.titleMedium?.copyWith(
                  color: context.palette.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              PrimaryButton(
                label: context.l10n.rewardsViewMyRewards,
                onPressed: () => context.pushReplacement(RewardsRoutes.mine),
              ),
              const SizedBox(height: AppSpacing.lg),
              Container(
                constraints: const BoxConstraints(minHeight: 90),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.lg,
                ),
                decoration: BoxDecoration(
                  color: context.palette.surfaceMuted,
                  borderRadius: AppRadii.lgAll,
                  border: Border.all(
                    color: context.palette.accentGold,
                    width: 1.5,
                    style: BorderStyle.solid,
                  ),
                ),
                child: Text(
                  redemption?.code ?? '',
                  textAlign: TextAlign.center,
                  style: context.text.headlineSmall?.copyWith(
                    color: context.palette.ink,
                    letterSpacing: 2,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                context.l10n.rewardsPrototypeCodeNote,
                textAlign: TextAlign.center,
                style: context.text.bodySmall?.copyWith(
                  color: context.palette.textSecondary,
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
