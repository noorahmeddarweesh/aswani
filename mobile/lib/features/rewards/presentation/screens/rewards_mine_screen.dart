import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/responsive/window_size.dart';
import '../../../../core/result/result.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../domain/entities/rewards.dart';
import '../viewmodels/rewards_view_models.dart';
import '../widgets/rewards_widgets.dart';
import '../../../../shared/widgets/motion.dart';

class RewardsMineScreen extends ConsumerStatefulWidget {
  const RewardsMineScreen({super.key});

  @override
  ConsumerState<RewardsMineScreen> createState() => _RewardsMineScreenState();
}

class _RewardsMineScreenState extends ConsumerState<RewardsMineScreen> {
  RedemptionStatus _status = RedemptionStatus.active;
  final Set<String> _using = {};
  String? _errorCode;

  Future<void> _use(String id) async {
    if (_using.contains(id)) return;
    setState(() {
      _using.add(id);
      _errorCode = null;
    });
    final result = await ref
        .read(rewardMineViewModelProvider(_status).notifier)
        .useRedemption(id);
    if (!mounted) return;
    setState(() => _using.remove(id));
    switch (result) {
      case Success():
        ref.invalidate(rewardRedemptionsProvider);
        ref.invalidate(rewardsSummaryProvider);
      case Error(:final failure):
        setState(() => _errorCode = failure.code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final redemptions = ref.watch(rewardMineViewModelProvider(_status));
    return Scaffold(
      appBar: const RewardsTopBar(),
      body: SafeArea(
        top: false,
        child: MaxWidthBox(
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(rewardMineViewModelProvider(_status));
              await ref.read(rewardMineViewModelProvider(_status).future);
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
                  l10n.rewardsMineHeadline,
                  style: context.text.headlineMedium?.copyWith(
                    color: context.palette.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.xxs),
                  decoration: BoxDecoration(
                    color: context.palette.surfaceMuted,
                    borderRadius: AppRadii.pillAll,
                  ),
                  child: Row(
                    children: [
                      for (final (index, status) in [
                        RedemptionStatus.active,
                        RedemptionStatus.used,
                        RedemptionStatus.expired,
                      ].indexed) ...[
                        if (index > 0) const SizedBox(width: AppSpacing.xxs),
                        Expanded(
                          child: InkWell(
                            borderRadius: AppRadii.pillAll,
                            onTap: () => setState(() {
                              _status = status;
                              _errorCode = null;
                            }),
                            child: Container(
                              alignment: Alignment.center,
                              constraints: const BoxConstraints(minHeight: 48),
                              decoration: BoxDecoration(
                                color: _status == status
                                    ? context.colors.surface
                                    : Colors.transparent,
                                borderRadius: AppRadii.pillAll,
                              ),
                              child: Text(
                                switch (status) {
                                  RedemptionStatus.active => l10n.rewardsActive,
                                  RedemptionStatus.used => l10n.rewardsUsed,
                                  RedemptionStatus.expired =>
                                    l10n.rewardsExpired,
                                },
                                style: context.text.bodyMedium?.copyWith(
                                  color: context.palette.ink,
                                  fontWeight: _status == status
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (_errorCode != null) ...[
                  Text(
                    l10n.errorFor(_errorCode!),
                    textAlign: TextAlign.center,
                    style: context.text.bodyMedium?.copyWith(
                      color: context.colors.error,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                ...switch (redemptions) {
                  AsyncData(:final value) when value.data.isEmpty => [
                    EmptyState(
                      message: switch (_status) {
                        RedemptionStatus.active => l10n.rewardsEmptyActive,
                        RedemptionStatus.used => l10n.rewardsEmptyUsed,
                        RedemptionStatus.expired => l10n.rewardsEmptyExpired,
                      },
                      icon: LucideIcons.gift,
                    ),
                  ],
                  AsyncData(:final value) => [
                    for (final redemption in value.data)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: _RedemptionCard(
                          redemption: redemption,
                          active: _status == RedemptionStatus.active,
                          using: _using.contains(redemption.id),
                          onUse: () => _use(redemption.id),
                        ),
                      ),
                  ],
                  AsyncError(:final error) => [
                    ErrorState(
                      message: l10n.errorFor(
                        error is Failure ? error.code : ErrorCodes.unknown,
                      ),
                      onRetry: () =>
                          ref.invalidate(rewardMineViewModelProvider(_status)),
                    ),
                  ],
                  _ => const [
                    SkeletonBox(height: 180),
                    SizedBox(height: AppSpacing.md),
                    SkeletonBox(height: 180),
                  ],
                },
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _RedemptionCard extends StatelessWidget {
  const _RedemptionCard({
    required this.redemption,
    required this.active,
    required this.using,
    required this.onUse,
  });

  final Redemption redemption;
  final bool active;
  final bool using;
  final VoidCallback onUse;

  String _date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  @override
  Widget build(BuildContext context) {
    final languageCode = Localizations.localeOf(context).languageCode;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: AppRadii.xlAll,
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            redemption.title(languageCode),
            style: context.text.titleLarge?.copyWith(
              color: context.palette.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${_date(redemption.redeemedAt)} · ${context.l10n.rewardsDemoRedemption}',
            style: context.text.bodyMedium?.copyWith(
              color: context.palette.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(
            constraints: const BoxConstraints(minHeight: 70),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: AppRadii.lgAll,
              border: Border.all(color: context.palette.accentGold),
            ),
            child: Text(
              redemption.code,
              textAlign: TextAlign.center,
              style: context.text.headlineSmall?.copyWith(
                color: context.palette.ink,
                letterSpacing: 2,
              ),
            ),
          ),
          if (active) ...[
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(AppSpacing.buttonHeight),
              ),
              onPressed: using ? null : onUse,
              child: using
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(context.l10n.rewardsSimulateUse),
            ),
          ],
        ],
      ),
    );
  }
}
