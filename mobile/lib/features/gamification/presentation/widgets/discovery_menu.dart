import 'dart:ui' show ImageFilter;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/app_shell.dart';
import '../../../../shared/widgets/circle_icon_button.dart';
import '../../../../shared/widgets/motion.dart';
import '../../gamification_routes.dart';

/// "Your next discovery": the card the "+" button opens over the page.
/// The page behind is blurred and dimmed; tapping it closes the card.
class DiscoveryMenu extends ConsumerWidget {
  const DiscoveryMenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final open = ref.watch(discoveryMenuOpenProvider);
    final close = ref.read(discoveryMenuOpenProvider.notifier).close;
    final reduced = AppMotion.reduced(context);
    final duration = reduced ? Duration.zero : AppMotion.medium;

    return IgnorePointer(
      ignoring: !open,
      child: AnimatedOpacity(
        opacity: open ? 1 : 0,
        duration: duration,
        curve: AppMotion.standard,
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: close,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                  child: ColoredBox(
                    color: context.colors.scrim.withValues(alpha: 0.35),
                  ),
                ),
              ),
            ),
            if (open)
              Align(
                alignment: Alignment.bottomCenter,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: FadeSlideIn(child: _MenuCard(onClose: close)),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: AppRadii.xlAll,
        boxShadow: [
          BoxShadow(
            color: context.colors.primary.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: context.colors.surface,
        borderRadius: AppRadii.xlAll,
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        l10n.discoveryTitle,
                        style: context.text.titleLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  CircleIconButton(
                    icon: LucideIcons.x,
                    tooltip: l10n.discoveryClose,
                    onPressed: onClose,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final width =
                        (constraints.maxWidth - 2 * AppSpacing.xs) / 3;
                    return Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.md,
                      children: [
                        for (final item in DiscoveryItem.values)
                          SizedBox(
                            width: width,
                            child: _MenuTile(
                              item: item,
                              onTap: () {
                                Haptics.selection();
                                onClose();
                                context.push(item.route);
                              },
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({required this.item, required this.onTap});

  final DiscoveryItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final tint = item.gold
        ? palette.accentGold.withValues(alpha: 0.14)
        : palette.surfaceMuted;
    final iconColor = item.gold ? palette.accentGold : palette.link;
    final label = item.label(context.l10n);

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: PressableScale(
        child: InkWell(
          borderRadius: AppRadii.lgAll,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: tint,
                    borderRadius: AppRadii.lgAll,
                    border: Border.all(color: palette.border),
                  ),
                  child: Icon(item.icon, color: iconColor, size: 24),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodySmall?.copyWith(color: palette.ink),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
