import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/assets/app_images.dart';
import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/responsive/window_size.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../home/presentation/widgets/home_cards.dart';
import '../../../places/places_routes.dart';
import '../../chatbot_providers.dart';
import '../../chatbot_routes.dart';

class SmartSyenuScreen extends ConsumerStatefulWidget {
  const SmartSyenuScreen({super.key});

  @override
  ConsumerState<SmartSyenuScreen> createState() => _SmartSyenuScreenState();
}

class _SmartSyenuScreenState extends ConsumerState<SmartSyenuScreen> {
  final _promptController = TextEditingController();

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final latest = ref.watch(latestConversationProvider);
    final picks = suggestionsProvider(('', ''));
    final curated = ref.watch(picks);

    final interests = [
      (LucideIcons.landmark, l10n.smartSyenuHistory, 'history'),
      (LucideIcons.waves, l10n.smartSyenuNature, 'nature'),
      (LucideIcons.palette, l10n.smartSyenuNubian, 'nubian'),
      (LucideIcons.compass, l10n.smartSyenuActivities, 'activities'),
      (LucideIcons.utensils, l10n.interestFood, 'food'),
    ];

    return Scaffold(
      appBar: AppTopBar(title: l10n.smartSyenuTitle),
      body: SafeArea(
        top: false,
        child: MaxWidthBox(
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.lg,
              AppSpacing.screen,
              AppSpacing.xxl,
            ),
            children: [
              _HeroPrompt(
                controller: _promptController,
                onSend: _openPrompt,
                onPlanDay: () => context.push(
                  ChatbotRoutes.chat(
                    initialMessage: l10n.smartSyenuPlanDay,
                    intent: 'plan_day',
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(l10n.smartSyenuInterests, style: context.text.titleLarge),
              const SizedBox(height: AppSpacing.md),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: AppSpacing.sm,
                crossAxisSpacing: AppSpacing.sm,
                mainAxisExtent: 72,
                children: [
                  for (final (icon, label, interest) in interests)
                    _InterestTile(
                      icon: icon,
                      label: label,
                      onTap: () =>
                          context.push(ChatbotRoutes.suggestions(interest)),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(l10n.smartSyenuPickedForYou, style: context.text.titleLarge),
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                height: 214,
                child: switch (curated) {
                  AsyncData(:final value) when value.page.items.isEmpty =>
                    EmptyState(message: l10n.suggestionsEmpty),
                  AsyncData(:final value) => ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: value.page.items.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(width: AppSpacing.md),
                    itemBuilder: (_, index) {
                      final place = value.page.items[index].place;
                      return CuratedPlaceCard(
                        place: place,
                        onTap: () => context.push(PlacesRoutes.place(place.id)),
                        onBookmark: () =>
                            ref.read(picks.notifier).toggleBookmark(place.id),
                      );
                    },
                  ),
                  AsyncError() => ErrorState(
                    message: l10n.errorUnknown,
                    onRetry: () => ref.invalidate(picks),
                  ),
                  _ => const Row(
                    children: [
                      SkeletonBox(width: 220, height: 142),
                      SizedBox(width: AppSpacing.md),
                      SkeletonBox(width: 220, height: 142),
                    ],
                  ),
                },
              ),
              const SizedBox(height: AppSpacing.xl),
              switch (latest) {
                AsyncData(:final value) when value != null => FilledButton(
                  onPressed: () => context.push(
                    ChatbotRoutes.chat(conversationId: value.id),
                  ),
                  child: Text(l10n.smartSyenuContinue),
                ),
                AsyncError(:final error) => ErrorState(
                  message: l10n.errorFor(
                    error is Failure ? error.code : ErrorCodes.unknown,
                  ),
                  onRetry: () => ref.invalidate(latestConversationProvider),
                ),
                AsyncData() => const SizedBox.shrink(),
                _ => const SkeletonBox(height: 52),
              },
              const SizedBox(height: AppSpacing.md),
              Text(
                l10n.smartSyenuExperimental,
                textAlign: TextAlign.center,
                style: context.text.bodySmall?.copyWith(
                  color: context.palette.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openPrompt() {
    final text = _promptController.text.trim();
    if (text.isEmpty) return;
    _promptController.clear();
    FocusScope.of(context).unfocus();
    context.push(ChatbotRoutes.chat(initialMessage: text));
  }
}

class _HeroPrompt extends StatelessWidget {
  const _HeroPrompt({
    required this.controller,
    required this.onSend,
    required this.onPlanDay,
  });

  final TextEditingController controller;
  final VoidCallback onSend;
  final VoidCallback onPlanDay;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ClipRRect(
      borderRadius: AppRadii.xlAll,
      child: Stack(
        children: [
          const Positioned.fill(child: AppImage(AppImages.homeHero)),
          const Positioned.fill(child: PhotoScrim(strength: 0.82)),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 92),
                Text(
                  l10n.smartSyenuHeroTitle,
                  style: context.text.displayMedium?.copyWith(
                    color: context.palette.onBrandSurface,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.smartSyenuHeroSubtitle,
                  style: context.text.bodyMedium?.copyWith(
                    color: context.palette.onBrandSurface.withValues(
                      alpha: 0.88,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                TextField(
                  controller: controller,
                  onTapOutside: (_) => FocusScope.of(context).unfocus(),
                  maxLength: 500,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => onSend(),
                  decoration: InputDecoration(
                    hintText: l10n.smartSyenuPromptHint,
                    counterText: '',
                    suffixIcon: IconButton(
                      tooltip: l10n.chatSend,
                      onPressed: onSend,
                      icon: const Icon(LucideIcons.send),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton.icon(
                  onPressed: onPlanDay,
                  icon: const Icon(LucideIcons.calendarDays),
                  label: Text(l10n.smartSyenuPlanDay),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InterestTile extends StatelessWidget {
  const _InterestTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: AppRadii.lgAll,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      decoration: BoxDecoration(
        color: context.palette.surfaceMuted,
        borderRadius: AppRadii.lgAll,
      ),
      child: Row(
        children: [
          Icon(icon, color: context.palette.link),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              label,
              style: context.text.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
