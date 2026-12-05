import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/responsive/window_size.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../hidden_gems_routes.dart';
import '../viewmodels/hidden_gems_view_models.dart';
import '../widgets/gem_widgets.dart';

/// Every hidden gem, one under the other.
class GemsListScreen extends ConsumerWidget {
  const GemsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final async = ref.watch(gemsHubProvider);
    return Scaffold(
      appBar: AppTopBar(title: l10n.gemsAll),
      body: SafeArea(
        top: false,
        child: MaxWidthBox(
          child: switch (async) {
            AsyncData(:final value) when value.gems.isEmpty => EmptyState(
              message: l10n.gemsEmpty,
              icon: LucideIcons.sparkles,
            ),
            AsyncData(:final value) => ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.xs,
                AppSpacing.screen,
                AppSpacing.xxl,
              ),
              itemCount: value.gems.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xl),
              itemBuilder: (context, i) => GemCard(
                key: ValueKey(value.gems[i].gem.id),
                summary: value.gems[i],
                onTap: () =>
                    context.push(HiddenGemsRoutes.gem(value.gems[i].gem.id)),
              ),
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
                  SkeletonBox(height: 300),
                  SizedBox(height: AppSpacing.lg),
                  SkeletonBox(height: 300),
                ],
              ),
            ),
          },
        ),
      ),
    );
  }
}
