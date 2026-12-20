import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/responsive/window_size.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../../shared/widgets/eyebrow.dart';
import '../../../../shared/widgets/motion.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../domain/entities/hidden_gem.dart';
import '../../hidden_gems_routes.dart';
import '../viewmodels/hidden_gems_view_models.dart';
import '../widgets/gem_widgets.dart';

/// "Discovery Clues": one clue at a time, then the destination.
class GemCluesScreen extends ConsumerStatefulWidget {
  const GemCluesScreen({super.key, required this.gemId});

  final String gemId;

  @override
  ConsumerState<GemCluesScreen> createState() => _GemCluesScreenState();
}

class _GemCluesScreenState extends ConsumerState<GemCluesScreen> {
  bool _busy = false;

  GemViewModel get _vm => ref.read(gemProvider(widget.gemId).notifier);

  Future<void> _run(Future<String?> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    final error = await action();
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(context.l10n.errorFor(error))));
      return;
    }
    Haptics.confirm();
  }

  void _toDestination() => context.canPop()
      ? context.pop()
      : context.go(HiddenGemsRoutes.gem(widget.gemId));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final async = ref.watch(gemProvider(widget.gemId));
    return Scaffold(
      appBar: AppTopBar(title: l10n.gemCluesTitle),
      body: SafeArea(
        top: false,
        child: MaxWidthBox(
          child: switch (async) {
            AsyncData(:final value) => _body(context, value),
            AsyncError(:final error) => ErrorState(
              message: l10n.errorFor(
                error is Failure ? error.code : ErrorCodes.unknown,
              ),
              onRetry: () => ref.invalidate(gemProvider(widget.gemId)),
            ),
            _ => const Padding(
              padding: AppSpacing.screenPadding,
              child: Column(
                children: [
                  SkeletonBox(height: 140, width: 140),
                  SizedBox(height: AppSpacing.lg),
                  SkeletonBox(height: 72),
                  SizedBox(height: AppSpacing.sm),
                  SkeletonBox(height: 72),
                ],
              ),
            ),
          },
        ),
      ),
    );
  }

  Widget _body(BuildContext context, HiddenGem gem) {
    final l10n = context.l10n;
    final palette = context.palette;
    final lang = Localizations.localeOf(context).languageCode;
    final revealed = gem.revealedCount;
    final total = gem.clueCount;
    final (label, action) = switch (gem.status) {
      GemStatus.hunting => (l10n.gemRevealNext, () => _run(_vm.revealClue)),
      GemStatus.cluesRevealed => (
        l10n.gemRevealDestination,
        () => _run(() async {
          final error = await _vm.revealDestination();
          if (error == null && mounted) _toDestination();
          return error;
        }),
      ),
      GemStatus.revealed || GemStatus.discovered => (
        l10n.gemSeeDestination,
        () async => _toDestination(),
      ),
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.md,
        AppSpacing.screen,
        AppSpacing.xxl,
      ),
      children: [
        Center(
          child: CompassMedallion(
            revealed: revealed,
            total: total,
            done: gem.status.destinationKnown,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Eyebrow(
          l10n.gemEyebrow(gem.tag(lang).toUpperCase()),
          color: palette.accentGold,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          gem.huntTitle(lang),
          textAlign: TextAlign.center,
          style: context.text.headlineLarge,
        ),
        const SizedBox(height: AppSpacing.xl),
        for (var n = 1; n <= total; n++) ...[
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: ClueTile(
              key: ValueKey('clue_${n}_${n <= revealed}'),
              number: n,
              clue: n <= revealed ? gem.clues[n - 1] : null,
              total: total,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        const SizedBox(height: AppSpacing.sm),
        ClipRRect(
          borderRadius: AppRadii.pillAll,
          child: LinearProgressIndicator(
            value: total == 0 ? 0 : revealed / total,
            minHeight: 6,
            backgroundColor: palette.surfaceMuted,
            color: palette.accentGold,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.gemCluesCount(revealed, total),
          textAlign: TextAlign.center,
          style: context.text.bodySmall,
        ),
        const SizedBox(height: AppSpacing.xl),
        PrimaryButton(label: label, loading: _busy, onPressed: action),
      ],
    );
  }
}
