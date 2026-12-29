import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../team_routes.dart';
import '../viewmodels/team_view_models.dart';
import '../widgets/team_widgets.dart';
import '../../../../shared/widgets/motion.dart';

class TeamFindScreen extends ConsumerStatefulWidget {
  const TeamFindScreen({super.key});

  @override
  ConsumerState<TeamFindScreen> createState() => _TeamFindScreenState();
}

class _TeamFindScreenState extends ConsumerState<TeamFindScreen> {
  final _search = TextEditingController();
  Timer? _searchDebounce;
  String _query = '';

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  // One request when the typing stops, not one per letter.
  void _searchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _query = value.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final teams = ref.watch(publicTeamsProvider((_query, 1, 20)));
    return Scaffold(
      appBar: const TeamTopBar(),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen,
            AppSpacing.lg,
            AppSpacing.screen,
            AppSpacing.xxl,
          ),
          children: staggered([
            Text(
              l10n.teamFindHeadline,
              style: context.text.headlineMedium?.copyWith(
                color: context.palette.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.teamFindSubtitle,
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
                hintText: l10n.teamSearchHint,
                prefixIcon: const Icon(LucideIcons.search),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ...switch (teams) {
              AsyncData(:final value) when value.data.isEmpty => [
                EmptyState(
                  message: l10n.teamNoPublicTeams,
                  icon: LucideIcons.compass,
                ),
              ],
              AsyncData(:final value) => [
                for (final team in value.data) ...[
                  TeamCard(
                    key: ValueKey(team.id),
                    team: team,
                    showProgress: true,
                    onTap: () => context.push(TeamRoutes.detail(team.id)),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
              ],
              AsyncError(:final error) => [
                ErrorState(
                  message: l10n.errorFor(
                    error is Failure ? error.code : ErrorCodes.unknown,
                  ),
                  onRetry: () =>
                      ref.invalidate(publicTeamsProvider((_query, 1, 20))),
                ),
              ],
              _ => const [
                SkeletonBox(height: 130),
                SizedBox(height: AppSpacing.md),
                SkeletonBox(height: 130),
              ],
            },
          ]),
        ),
      ),
    );
  }
}
