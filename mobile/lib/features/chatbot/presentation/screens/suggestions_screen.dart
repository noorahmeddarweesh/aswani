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
import '../../../places/places_routes.dart';
import '../../chatbot_providers.dart';
import '../../chatbot_routes.dart';
import '../../domain/entities/recommendation.dart';
import '../widgets/suggestion_card.dart';

class SuggestionsScreen extends ConsumerStatefulWidget {
  const SuggestionsScreen({super.key, required this.interest});

  final String interest;

  @override
  ConsumerState<SuggestionsScreen> createState() => _SuggestionsScreenState();
}

class _SuggestionsScreenState extends ConsumerState<SuggestionsScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _submit(String value) {
    FocusScope.of(context).unfocus();
    setState(() => _query = value.trim());
  }

  @override
  Widget build(BuildContext context) {
    final interest = widget.interest;
    final l10n = context.l10n;
    final provider = suggestionsProvider((interest, _query));
    final async = ref.watch(provider);
    final vm = ref.read(provider.notifier);
    final interestLabel = _interestLabel(
      context,
      RecommendationInterest.fromWire(interest),
    );

    return Scaffold(
      appBar: AppTopBar(title: l10n.suggestionsTitle),
      body: SafeArea(
        top: false,
        child: MaxWidthBox(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screen,
                ),
                child: TextField(
                  controller: _search,
                  maxLength: 200,
                  textInputAction: TextInputAction.search,
                  onSubmitted: _submit,
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: l10n.suggestionsSearchHint,
                    prefixIcon: IconButton(
                      tooltip: l10n.suggestionsSearchHint,
                      icon: const Icon(LucideIcons.search),
                      onPressed: () => _submit(_search.text),
                    ),
                    suffixIcon: IconButton(
                      tooltip: MaterialLocalizations.of(context)
                          .deleteButtonTooltip,
                      icon: const Icon(LucideIcons.x),
                      onPressed: () {
                        _search.clear();
                        _submit('');
                      },
                    ),
                  ),
                ),
              ),
              Expanded(
                child: switch (async) {
                  AsyncData(:final value) => RefreshIndicator(
                    onRefresh: vm.retry,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screen,
                        AppSpacing.lg,
                        AppSpacing.screen,
                        AppSpacing.xxl,
                      ),
                      children: [
                        Text(
                          l10n.suggestionsSubtitle(interestLabel),
                          style: context.text.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final selected =
                                await showModalBottomSheet<
                                  RecommendationInterest
                                >(
                                  context: context,
                                  builder: (sheet) => SafeArea(
                                    child: ListView(
                                      shrinkWrap: true,
                                      children: [
                                        for (final option
                                            in RecommendationInterest.values)
                                          ListTile(
                                            title: Text(
                                              _interestLabel(context, option),
                                            ),
                                            selected: option.name == interest,
                                            onTap: () =>
                                                Navigator.pop(sheet, option),
                                          ),
                                      ],
                                    ),
                                  ),
                                );
                            if (context.mounted &&
                                selected != null &&
                                selected.name != interest) {
                              context.pushReplacement(
                                ChatbotRoutes.suggestions(selected.name),
                              );
                            }
                          },
                          icon: const Icon(LucideIcons.slidersHorizontal),
                          label: Text(l10n.suggestionsCustomizeSearch),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        if (value.page.items.isEmpty)
                          EmptyState(message: l10n.suggestionsEmpty)
                        else
                          for (final item in value.page.items) ...[
                            SuggestionCard(
                              item: item,
                              onBookmark: () =>
                                  vm.toggleBookmark(item.place.id),
                              onDetails: () => context.push(
                                PlacesRoutes.place(item.place.id),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                          ],
                        if (value.page.hasMore)
                          OutlinedButton(
                            onPressed: vm.loadMore,
                            child: value.isLoadingMore
                                ? const SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(l10n.suggestionsViewMore),
                          ),
                      ],
                    ),
                  ),
                  AsyncError(:final error) => ErrorState(
                    message: l10n.errorFor(
                      error is Failure ? error.code : ErrorCodes.unknown,
                    ),
                    onRetry: vm.retry,
                  ),
                  _ => ListView(
                    padding: AppSpacing.screenPadding,
                    children: const [
                      SkeletonBox(height: 24),
                      SizedBox(height: AppSpacing.lg),
                      SkeletonBox(height: 52),
                      SizedBox(height: AppSpacing.lg),
                      SkeletonBox(height: 360),
                      SizedBox(height: AppSpacing.lg),
                      SkeletonBox(height: 360),
                    ],
                  ),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _interestLabel(
    BuildContext context,
    RecommendationInterest interest,
  ) => switch (interest) {
    RecommendationInterest.history => context.l10n.interestHistorical,
    RecommendationInterest.nubian => context.l10n.interestNubian,
    RecommendationInterest.nature => context.l10n.interestNature,
    RecommendationInterest.food => context.l10n.interestFood,
    RecommendationInterest.activities => context.l10n.smartSyenuActivities,
  };
}
