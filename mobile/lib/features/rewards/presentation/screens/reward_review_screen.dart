import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/responsive/window_size.dart';
import '../../../../core/result/result.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../domain/entities/rewards.dart';
import '../../rewards_routes.dart';
import '../viewmodels/rewards_view_models.dart';
import '../widgets/rewards_widgets.dart';
import '../../../../shared/widgets/motion.dart';

class RewardReviewScreen extends ConsumerStatefulWidget {
  const RewardReviewScreen({super.key, required this.rewardId});

  final String rewardId;

  @override
  ConsumerState<RewardReviewScreen> createState() => _RewardReviewScreenState();
}

class _RewardReviewScreenState extends ConsumerState<RewardReviewScreen> {
  late final String _idempotencyKey;
  bool _confirming = false;
  String? _errorCode;

  @override
  void initState() {
    super.initState();
    final random = Random();
    _idempotencyKey =
        'reward-${widget.rewardId}-${DateTime.now().microsecondsSinceEpoch}-${random.nextInt(1 << 32)}';
  }

  Future<void> _confirm() async {
    if (_confirming) return;
    setState(() {
      _confirming = true;
      _errorCode = null;
    });
    final result = await ref
        .read(rewardDetailViewModelProvider(widget.rewardId).notifier)
        .redeem(_idempotencyKey);
    if (!mounted) return;
    setState(() => _confirming = false);
    switch (result) {
      case Success(:final value):
        ref.invalidate(rewardsSummaryProvider);
        ref.invalidate(rewardRedemptionsProvider);
        context.pushReplacement(RewardsRoutes.ready, extra: value);
      case Error(:final failure):
        setState(() => _errorCode = failure.code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(rewardDetailProvider(widget.rewardId));
    final summary = ref.watch(rewardsSummaryProvider);
    Widget content;
    if (detail is AsyncData<RewardDetail> &&
        summary is AsyncData<RewardSummary>) {
      final detailValue = detail.value;
      final balance = summary.value;
      content = ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.lg,
          AppSpacing.screen,
          AppSpacing.xxl,
        ),
        children: staggered([
          Text(
            context.l10n.rewardsReviewHeadline,
            style: context.text.headlineMedium?.copyWith(
              color: context.palette.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            height: 220,
            child: AppImage(
              detailValue.image,
              fit: BoxFit.cover,
              borderRadius: AppRadii.xlAll,
              semanticLabel: detailValue.title(
                Localizations.localeOf(context).languageCode,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            detailValue.title(Localizations.localeOf(context).languageCode),
            style: context.text.titleLarge?.copyWith(
              color: context.palette.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: context.palette.surfaceMuted,
              borderRadius: AppRadii.xlAll,
            ),
            child: Column(
              children: [
                _BalanceRow(
                  label: context.l10n.rewardsCurrentBalance,
                  value: balance.coins,
                ),
                const SizedBox(height: AppSpacing.lg),
                _BalanceRow(
                  label: context.l10n.rewardsCost,
                  value: detailValue.costCoins,
                ),
                const SizedBox(height: AppSpacing.lg),
                _BalanceRow(
                  label: context.l10n.rewardsRemaining,
                  value: balance.coins - detailValue.costCoins,
                ),
              ],
            ),
          ),
          if (_errorCode != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              context.l10n.errorFor(_errorCode!),
              textAlign: TextAlign.center,
              style: context.text.bodyMedium?.copyWith(
                color: context.colors.error,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(
            label: context.l10n.rewardsConfirmRedemption,
            loading: _confirming,
            onPressed: _confirming ? null : _confirm,
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: _confirming
                ? null
                : () => context.canPop()
                      ? context.pop()
                      : context.go(RewardsRoutes.detail(widget.rewardId)),
            child: Text(context.l10n.rewardsCancel),
          ),
        ]),
      );
    } else if (detail is AsyncError<RewardDetail>) {
      final error = detail.error;
      content = ErrorState(
        message: context.l10n.errorFor(
          error is Failure ? error.code : ErrorCodes.unknown,
        ),
        onRetry: () {
          ref.invalidate(rewardDetailProvider(widget.rewardId));
          ref.invalidate(rewardsSummaryProvider);
        },
      );
    } else if (summary is AsyncError<RewardSummary>) {
      final error = summary.error;
      content = ErrorState(
        message: context.l10n.errorFor(
          error is Failure ? error.code : ErrorCodes.unknown,
        ),
        onRetry: () => ref.invalidate(rewardsSummaryProvider),
      );
    } else {
      content = const Padding(
        padding: EdgeInsets.all(AppSpacing.screen),
        child: Column(
          children: [
            SkeletonBox(height: 220),
            SizedBox(height: AppSpacing.lg),
            SkeletonBox(height: 56),
            SizedBox(height: AppSpacing.md),
            SkeletonBox(height: 180),
          ],
        ),
      );
    }
    return Scaffold(
      appBar: const RewardsTopBar(),
      body: SafeArea(top: false, child: MaxWidthBox(child: content)),
    );
  }
}

class _BalanceRow extends StatelessWidget {
  const _BalanceRow({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: context.text.bodyLarge?.copyWith(color: context.palette.ink),
        ),
      ),
      Text(
        '${value.clamp(0, 1 << 31)} ${context.l10n.rewardsSyenuCoins}',
        style: context.text.titleSmall?.copyWith(
          color: context.palette.ink,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  );
}
