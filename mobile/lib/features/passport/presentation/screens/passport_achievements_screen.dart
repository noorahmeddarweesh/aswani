import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/responsive/window_size.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../../shared/widgets/state_views.dart';
import '../viewmodels/passport_view_models.dart';
import '../widgets/passport_widgets.dart';

/// Explorer Achievements: how many are done, and every badge.
class PassportAchievementsScreen extends ConsumerWidget {
  const PassportAchievementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final async = ref.watch(achievementsProvider);
    final rank = ref.watch(passportSummaryProvider).value?.rankTitle(lang);
    return Scaffold(
      appBar: AppTopBar(title: l10n.passportAchievements),
      body: SafeArea(
        top: false,
        child: MaxWidthBox(
          child: switch (async) {
            AsyncData(:final value) => ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.xs,
                AppSpacing.screen,
                AppSpacing.xxl,
              ),
              children: [
                AchievementsView(achievements: value, rankTitle: rank),
              ],
            ),
            AsyncError(:final error) => ErrorState(
              message: l10n.errorFor(
                error is Failure ? error.code : ErrorCodes.unknown,
              ),
              onRetry: () => ref.invalidate(achievementsProvider),
            ),
            _ => const Padding(
              padding: AppSpacing.screenPadding,
              child: Column(
                children: [
                  SkeletonBox(height: 180),
                  SizedBox(height: AppSpacing.lg),
                  SkeletonBox(height: 180),
                ],
              ),
            ),
          },
        ),
      ),
    );
  }
}
