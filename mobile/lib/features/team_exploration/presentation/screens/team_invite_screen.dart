import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/responsive/window_size.dart';
import '../../../../core/result/result.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../../shared/widgets/user_avatar.dart';
import '../../domain/entities/team.dart';
import '../../team_routes.dart';
import '../viewmodels/team_view_models.dart';
import '../widgets/team_widgets.dart';
import '../../../../shared/widgets/motion.dart';

class TeamInviteScreen extends ConsumerStatefulWidget {
  const TeamInviteScreen({super.key, required this.teamId});

  final String teamId;

  @override
  ConsumerState<TeamInviteScreen> createState() => _TeamInviteScreenState();
}

class _TeamInviteScreenState extends ConsumerState<TeamInviteScreen> {
  final _search = TextEditingController();
  final _selected = <String>{};
  Timer? _searchDebounce;
  String _query = '';
  String? _errorCode;
  bool _sending = false;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _searchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      setState(() {
        _query = value.trim();
        _errorCode = null;
      });
    });
  }

  void _toggle(String userId) {
    setState(() {
      if (!_selected.add(userId)) _selected.remove(userId);
      _errorCode = null;
    });
  }

  Future<void> _sendInvitations() async {
    if (_selected.isEmpty || _sending) return;
    setState(() {
      _sending = true;
      _errorCode = null;
    });
    final result = await ref
        .read(teamDetailViewModelProvider(widget.teamId).notifier)
        .invite(_selected.toList());
    if (!mounted) return;
    setState(() => _sending = false);
    switch (result) {
      case Success(:final value):
        final messenger = ScaffoldMessenger.of(context);
        final message = context.l10n.teamInvitationsSent(value.sent);
        context.pop();
        messenger.showSnackBar(SnackBar(content: Text(message)));
      case Error(:final failure):
        setState(() => _errorCode = failure.code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final team = ref.watch(teamDetailViewModelProvider(widget.teamId));
    return Scaffold(
      appBar: const TeamTopBar(),
      body: SafeArea(
        top: false,
        child: MaxWidthBox(
          child: switch (team) {
            AsyncData(:final value) => _content(value),
            AsyncError(:final error) => ErrorState(
              message: context.l10n.errorFor(
                error is Failure ? error.code : ErrorCodes.unknown,
              ),
              onRetry: () =>
                  ref.invalidate(teamDetailViewModelProvider(widget.teamId)),
            ),
            _ => const Padding(
              padding: EdgeInsets.all(AppSpacing.screen),
              child: Column(
                children: [
                  SkeletonBox(height: 110),
                  SizedBox(height: AppSpacing.lg),
                  SkeletonBox(height: 56),
                  SizedBox(height: AppSpacing.md),
                  SkeletonBox(height: 88),
                  SizedBox(height: AppSpacing.sm),
                  SkeletonBox(height: 88),
                ],
              ),
            ),
          },
        ),
      ),
    );
  }

  Widget _content(TeamDetail team) {
    final l10n = context.l10n;
    final query = (widget.teamId, _query, 1, 20);
    final candidates = ref.watch(teamInviteCandidatesProvider(query));
    return RefreshIndicator(
      onRefresh: () => ref.refresh(teamInviteCandidatesProvider(query).future),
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
            l10n.teamInviteHeadline,
            style: context.text.headlineMedium?.copyWith(
              color: context.palette.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.teamInviteSubtitle(team.name),
            style: context.text.bodyLarge?.copyWith(
              color: context.palette.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            controller: _search,
            onChanged: _searchChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: l10n.teamSearchFriends,
              prefixIcon: const Icon(LucideIcons.search),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ...switch (candidates) {
            AsyncData(:final value) when value.data.isEmpty => [
              EmptyState(
                message: l10n.teamNoInviteCandidates,
                icon: LucideIcons.users,
              ),
            ],
            AsyncData(:final value) => [
              for (final candidate in value.data) ...[
                _CandidateRow(
                  key: ValueKey(candidate.userId),
                  candidate: candidate,
                  selected: _selected.contains(candidate.userId),
                  onToggle: () => _toggle(candidate.userId),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            ],
            AsyncError(:final error) => [
              ErrorState(
                message: l10n.errorFor(
                  error is Failure ? error.code : ErrorCodes.unknown,
                ),
                onRetry: () =>
                    ref.invalidate(teamInviteCandidatesProvider(query)),
              ),
            ],
            _ => [
              for (var i = 0; i < 4; i++) ...[
                const SkeletonBox(height: 78),
                const SizedBox(height: AppSpacing.sm),
              ],
            ],
          },
          if (_errorCode != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.errorFor(_errorCode!),
              textAlign: TextAlign.center,
              style: context.text.bodyMedium?.copyWith(
                color: context.colors.error,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          PrimaryButton(
            label: l10n.teamSendInvitations(_selected.length),
            loading: _sending,
            onPressed: _selected.isNotEmpty && !_sending
                ? _sendInvitations
                : null,
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(AppSpacing.buttonHeight),
            ),
            onPressed: () => context.push(TeamRoutes.quests(widget.teamId)),
            child: Text(l10n.teamChooseQuest),
          ),
        ]),
      ),
    );
  }
}

class _CandidateRow extends StatelessWidget {
  const _CandidateRow({
    super.key,
    required this.candidate,
    required this.selected,
    required this.onToggle,
  });

  final TeamInviteCandidate candidate;
  final bool selected;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 78),
    padding: const EdgeInsetsDirectional.only(
      start: AppSpacing.md,
      end: AppSpacing.xs,
    ),
    decoration: BoxDecoration(
      color: context.colors.surface,
      borderRadius: AppRadii.xlAll,
      border: Border.all(color: context.palette.border),
    ),
    child: Row(
      children: [
        UserAvatar(name: candidate.name, imageUrl: candidate.avatar, size: 44),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            candidate.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.titleSmall?.copyWith(
              color: context.palette.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        IconButton(
          tooltip: selected
              ? context.l10n.teamDeselectInvitee(candidate.name)
              : context.l10n.teamSelectInvitee(candidate.name),
          onPressed: onToggle,
          icon: Icon(
            selected ? LucideIcons.check : LucideIcons.plus,
            color: context.palette.ink,
          ),
        ),
      ],
    ),
  );
}
