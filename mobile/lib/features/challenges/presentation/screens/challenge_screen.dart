import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/network/upload.dart';
import '../../../../core/responsive/window_size.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/app_shell.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../../shared/widgets/eyebrow.dart';
import '../../../../shared/widgets/labeled_field.dart';
import '../../../../shared/widgets/motion.dart';
import '../../../../shared/widgets/photo_picker_field.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/selectable_option_card.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../challenges_routes.dart';
import '../../domain/entities/challenge.dart';
import '../viewmodels/challenges_view_models.dart';
import '../widgets/challenge_widgets.dart';

/// One challenge: details > active (log the action) > completed (claim) >
/// claimed. Ended challenges say so.
class ChallengeScreen extends ConsumerStatefulWidget {
  const ChallengeScreen({super.key, required this.challengeId});

  final String challengeId;

  @override
  ConsumerState<ChallengeScreen> createState() => _ChallengeScreenState();
}

class _ChallengeScreenState extends ConsumerState<ChallengeScreen> {
  final _review = TextEditingController();
  String? _placeId;
  UploadFile? _photo;
  String? _fieldError;
  bool _busy = false;

  @override
  void dispose() {
    _review.dispose();
    super.dispose();
  }

  ChallengeViewModel get _vm =>
      ref.read(challengeProvider(widget.challengeId).notifier);

  String _fieldMessage(String code) => switch (code) {
    'TOO_SHORT' => context.l10n.questsReviewTooShort,
    'TOO_LONG' => context.l10n.questsReviewTooLong,
    'REQUIRED' || 'INVALID' => context.l10n.questsFieldRequired,
    _ => context.l10n.errorFor(code),
  };

  Future<void> _act(Future<String?> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _fieldError = null;
    });
    final error = await action();
    if (!mounted) return;
    setState(() => _busy = false);
    if (error == null) return;
    const fieldCodes = {'TOO_SHORT', 'TOO_LONG', 'REQUIRED', 'INVALID'};
    const photoCodes = {'FILE_TOO_LARGE', 'UNSUPPORTED_FILE_TYPE'};
    if (fieldCodes.contains(error) || photoCodes.contains(error)) {
      setState(() => _fieldError = _fieldMessage(error));
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.l10n.errorFor(error))));
  }

  ChallengeProof? _proof(Challenge c) => switch (c.action) {
    ChallengeAction.visit => _placeId == null ? null : VisitProof(_placeId!),
    ChallengeAction.photo => _photo == null ? null : PhotoProof(_photo!),
    ChallengeAction.review => ReviewProof(_review.text),
    ChallengeAction.other => null,
  };

  Future<void> _log(Challenge c) => _act(() async {
    final error = await _vm.log(_proof(c));
    if (error == null) {
      // Ready for the next log of a multi-step challenge.
      _review.clear();
      _photo = null;
      _placeId = null;
      Haptics.confirm();
    }
    return error;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final async = ref.watch(challengeProvider(widget.challengeId));
    final c = async.value;
    final title = switch (c?.status) {
      ChallengeStatus.inProgress => l10n.questsActiveTitle,
      ChallengeStatus.completed || ChallengeStatus.claimed => l10n.questsTitle,
      _ => l10n.questsDetailsTitle,
    };

    return Scaffold(
      appBar: AppTopBar(title: title),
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
              children: switch (value.status) {
                ChallengeStatus.completed => _completed(value),
                ChallengeStatus.claimed => _claimed(value),
                _ => _details(value),
              },
            ),
            AsyncError(:final error) => ErrorState(
              message: l10n.errorFor(
                error is Failure ? error.code : ErrorCodes.unknown,
              ),
              onRetry: () =>
                  ref.invalidate(challengeProvider(widget.challengeId)),
            ),
            _ => const Padding(
              padding: AppSpacing.screenPadding,
              child: Column(
                children: [
                  SkeletonBox(height: 140),
                  SizedBox(height: AppSpacing.md),
                  SkeletonBox(height: 72),
                  SizedBox(height: AppSpacing.md),
                  SkeletonBox(height: 72),
                ],
              ),
            ),
          },
        ),
      ),
    );
  }

  List<Widget> _details(Challenge c) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final palette = context.palette;
    final onBrand = context.colors.onPrimary;
    final active = c.status == ChallengeStatus.inProgress;
    final ended = c.status == ChallengeStatus.expired;

    return [
      Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: context.colors.primary,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(AppRadii.xl),
            topRight: Radius.circular(AppRadii.xl),
            bottomLeft: Radius.circular(AppRadii.xl),
            bottomRight: Radius.circular(48),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Eyebrow(
                    c.period == ChallengePeriod.daily
                        ? l10n.questsDailyMission
                        : l10n.questsWeeklyMission,
                    color: palette.highlight,
                  ),
                ),
                Text(
                  '${c.progress}/${c.target}',
                  style: context.text.titleLarge?.copyWith(color: onBrand),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              c.title(lang),
              style: context.text.headlineMedium?.copyWith(color: onBrand),
            ),
            const SizedBox(height: AppSpacing.md),
            ChallengeProgressBar(challenge: c, onDark: true),
            const SizedBox(height: AppSpacing.xs),
            Text(
              timeLeft(l10n, c),
              style: context.text.bodySmall?.copyWith(
                color: onBrand.withValues(alpha: 0.75),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      _Box(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.questsWhatToDo, style: context.text.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            Text(c.description(lang), style: context.text.bodyMedium),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: palette.accentGold.withValues(alpha: 0.10),
          borderRadius: AppRadii.lgAll,
          border: Border.all(color: palette.accentGold.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            Icon(LucideIcons.trophy, color: palette.accentGold),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.questsYourReward, style: context.text.titleSmall),
                  Text(
                    l10n.questsRewardBody(c.xp),
                    style: context.text.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.lg),
      if (ended)
        EmptyState(message: l10n.questsEndedBody, icon: LucideIcons.clock)
      else if (!active)
        PrimaryButton(
          label: l10n.questsStart,
          loading: _busy,
          onPressed: () => _act(_vm.start),
        )
      else ...[
        ..._proofInput(c),
        const SizedBox(height: AppSpacing.lg),
        PrimaryButton(
          label: l10n.questsLog,
          loading: _busy,
          onPressed: c.action == ChallengeAction.other ? null : () => _log(c),
        ),
      ],
    ];
  }

  List<Widget> _proofInput(Challenge c) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    return switch (c.action) {
      ChallengeAction.visit => [
        LabeledField(
          label: l10n.questsChoosePlace,
          child: Column(
            children: [
              for (final p in c.places)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: SelectableOptionCard(
                    icon: LucideIcons.mapPin,
                    title: p.name(lang),
                    selected: _placeId == p.id,
                    onTap: () => setState(() {
                      _placeId = p.id;
                      _fieldError = null;
                    }),
                  ),
                ),
            ],
          ),
        ),
        if (_fieldError != null) _ErrorText(_fieldError!),
      ],
      ChallengeAction.photo => [
        PhotoPickerField(
          title: l10n.questsChoosePhoto,
          subtitle: l10n.questsPhotoHint,
          max: 1,
          photos: [?_photo],
          errorText: _fieldError,
          onChanged: (photos) => setState(() {
            _photo = photos.firstOrNull;
            _fieldError = null;
          }),
        ),
      ],
      ChallengeAction.review => [
        LabeledField(
          label: l10n.questsWriteReview,
          child: TextField(
            controller: _review,
            minLines: 4,
            maxLines: 8,
            maxLength: ReviewRules.max,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) {
              if (_fieldError != null) setState(() => _fieldError = null);
            },
            decoration: InputDecoration(
              hintText: l10n.questsReviewHint,
              errorText: _fieldError,
            ),
          ),
        ),
      ],
      ChallengeAction.other => const [],
    };
  }

  List<Widget> _completed(Challenge c) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    return [
      const SizedBox(height: AppSpacing.lg),
      Center(child: _Trophy(xp: c.xp)),
      const SizedBox(height: AppSpacing.md),
      Eyebrow(
        l10n.questsDoneEyebrow,
        color: context.palette.accentGold,
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: AppSpacing.xs),
      Text(
        c.title(lang),
        textAlign: TextAlign.center,
        style: context.text.headlineLarge,
      ),
      const SizedBox(height: AppSpacing.xs),
      Text(
        l10n.questsDoneBody,
        textAlign: TextAlign.center,
        style: context.text.bodyMedium,
      ),
      const SizedBox(height: AppSpacing.md),
      Center(
        child: Chip(
          avatar: Icon(LucideIcons.star, color: context.palette.accentGold),
          label: Text('+${l10n.questsXp(c.xp)}'),
        ),
      ),
      const SizedBox(height: AppSpacing.xl),
      PrimaryButton(
        label: l10n.questsClaim,
        loading: _busy,
        onPressed: () => _act(() async {
          final error = await _vm.claim();
          if (error == null) Haptics.confirm();
          return error;
        }),
      ),
      const SizedBox(height: AppSpacing.xs),
      TextButton(
        onPressed: () => ref.read(discoveryMenuOpenProvider.notifier).toggle(),
        child: Text(l10n.questsExploreMore),
      ),
    ];
  }

  List<Widget> _claimed(Challenge c) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final award = _vm.lastAward;
    return [
      const SizedBox(height: AppSpacing.lg),
      Center(child: _Trophy(xp: c.xp, done: true)),
      const SizedBox(height: AppSpacing.md),
      Text(
        l10n.questsClaimedTitle,
        textAlign: TextAlign.center,
        style: context.text.headlineLarge,
      ),
      const SizedBox(height: AppSpacing.xs),
      Text(
        c.title(lang),
        textAlign: TextAlign.center,
        style: context.text.bodyLarge,
      ),
      if (award != null && award > 0) ...[
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.questsClaimedBody(award),
          textAlign: TextAlign.center,
          style: context.text.titleSmall?.copyWith(
            color: context.palette.success,
          ),
        ),
      ],
      const SizedBox(height: AppSpacing.xl),
      PrimaryButton(
        label: l10n.questsAll,
        onPressed: () => context.canPop()
            ? context.pop()
            : context.go(ChallengesRoutes.list),
      ),
    ];
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      color: context.palette.surfaceMuted,
      borderRadius: AppRadii.lgAll,
    ),
    child: child,
  );
}

class _ErrorText extends StatelessWidget {
  const _ErrorText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.xxs),
    child: Text(
      text,
      style: context.text.bodySmall?.copyWith(color: context.colors.error),
    ),
  );
}

/// The arched trophy tile with "+XP" on a gold coin.
class _Trophy extends StatelessWidget {
  const _Trophy({required this.xp, this.done = false});

  final int xp;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final gold = context.palette.accentGold;
    const arch = BorderRadius.only(
      topLeft: Radius.circular(56),
      topRight: Radius.circular(56),
      bottomLeft: Radius.circular(AppRadii.xl),
      bottomRight: Radius.circular(AppRadii.xl),
    );
    return ExcludeSemantics(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.xs),
            decoration: BoxDecoration(
              color: gold.withValues(alpha: 0.15),
              borderRadius: arch,
            ),
            child: Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                color: context.colors.primary,
                borderRadius: arch,
              ),
              child: Icon(
                done ? LucideIcons.circleCheck : LucideIcons.trophy,
                color: gold,
                size: 44,
              ),
            ),
          ),
          PositionedDirectional(
            end: -4,
            bottom: -4,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.xxs,
              ),
              decoration: BoxDecoration(
                color: gold,
                borderRadius: AppRadii.pillAll,
                border: Border.all(color: context.colors.surface, width: 2),
              ),
              child: Text(
                '+$xp',
                style: context.text.labelLarge?.copyWith(
                  color: context.colors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
