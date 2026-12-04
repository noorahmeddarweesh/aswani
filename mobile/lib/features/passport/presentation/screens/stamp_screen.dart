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
import '../../../../shared/widgets/check_in_card.dart';
import '../../../../shared/widgets/circle_icon_button.dart';
import '../../../../shared/widgets/eyebrow.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../domain/entities/passport.dart';
import '../viewmodels/passport_view_models.dart';
import '../widgets/passport_widgets.dart';

/// One stamp: the place, why it is special, and the check-in that
/// collects it.
class StampScreen extends ConsumerWidget {
  const StampScreen({super.key, required this.stampId});

  final String stampId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final async = ref.watch(stampProvider(stampId));
    return Scaffold(
      body: switch (async) {
        AsyncData(:final value) => _Body(stamp: value),
        AsyncError(:final error) => SafeArea(
          child: Column(
            children: [
              const _BackRow(),
              Expanded(
                child: ErrorState(
                  message: l10n.errorFor(
                    error is Failure ? error.code : ErrorCodes.unknown,
                  ),
                  onRetry: () => ref.invalidate(stampProvider(stampId)),
                ),
              ),
            ],
          ),
        ),
        _ => const SafeArea(
          child: Padding(
            padding: AppSpacing.screenPadding,
            child: Column(
              children: [
                SkeletonBox(height: 260),
                SizedBox(height: AppSpacing.lg),
                SkeletonBox(height: 120),
                SizedBox(height: AppSpacing.lg),
                SkeletonBox(height: 200),
              ],
            ),
          ),
        ),
      },
    );
  }
}

class _BackRow extends StatelessWidget {
  const _BackRow();

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: CircleIconButton(
        icon: context.isRtl
            ? LucideIcons.chevronRight
            : LucideIcons.chevronLeft,
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        onPressed: () => context.pop(),
      ),
    ),
  );
}

class _Body extends ConsumerWidget {
  const _Body({required this.stamp});

  final Stamp stamp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final palette = context.palette;
    final lang = Localizations.localeOf(context).languageCode;
    final vm = ref.read(stampProvider(stamp.id).notifier);

    Future<String?> checkIn(CheckInProof proof) async {
      final error = await vm.checkIn(proof);
      final done = vm.lastCheckIn;
      if (error == null && done != null && context.mounted) {
        final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
        final unlocked = done.unlocked.map((a) => a.title(lang)).join(', ');
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              unlocked.isEmpty
                  ? l10n.stampJustCollected(done.xpAwarded)
                  : '${l10n.stampJustCollected(done.xpAwarded)}\n'
                        '${l10n.achievementUnlocked(unlocked)}',
            ),
          ),
        );
      }
      return error;
    }

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 280,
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
            background: AppImage(stamp.image, semanticLabel: stamp.name(lang)),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Eyebrow(
                    l10n.stampEyebrow(stampKindLabel(l10n, stamp.category)),
                    color: palette.accentGold,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(stamp.name(lang), style: context.text.headlineLarge),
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
                          stamp.location(lang),
                          style: context.text.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StampMark(stamp: stamp),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: AppSpacing.md),
                            Text(l10n.stampWhy, style: context.text.titleSmall),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              stamp.about(lang),
                              style: context.text.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  if (stamp.isCollected)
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
                                  l10n.stampCollectedTitle,
                                  style: context.text.titleSmall,
                                ),
                                Text(
                                  l10n.stampCollectedBody(
                                    formatDay(context, stamp.collectedAt!),
                                  ),
                                  style: context.text.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: palette.selectedTint,
                        borderRadius: AppRadii.xlAll,
                      ),
                      child: Row(
                        children: [
                          Icon(LucideIcons.shieldCheck, color: palette.link),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              l10n.stampVerifyNote,
                              style: context.text.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    CheckInCard(area: stamp.area, onConfirm: checkIn),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
