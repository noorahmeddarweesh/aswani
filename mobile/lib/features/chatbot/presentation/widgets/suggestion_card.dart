import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/bookmark_icon.dart';
import '../../domain/entities/recommendation.dart';

class SuggestionCard extends StatelessWidget {
  const SuggestionCard({
    super.key,
    required this.item,
    required this.onBookmark,
    required this.onDetails,
  });

  final RecommendationItem item;
  final VoidCallback onBookmark;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final place = item.place;
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: context.palette.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 190,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AppImage(
                  place.imagePath,
                  placeName: place.nameEn,
                  placeId: place.id,
                ),
                Positioned(
                  left: AppSpacing.md,
                  top: AppSpacing.md,
                  child: Material(
                    color: context.colors.surface,
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: place.isBookmarked
                          ? context.l10n.bookmarkRemove
                          : context.l10n.bookmarkAdd,
                      onPressed: onBookmark,
                      icon: BookmarkIcon(saved: place.isBookmarked),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xxs,
                  ),
                  decoration: BoxDecoration(
                    color: context.palette.surfaceMuted,
                    borderRadius: AppRadii.pillAll,
                  ),
                  child: Text(
                    place.label(lang),
                    style: context.text.bodySmall?.copyWith(
                      color: context.palette.link,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  place.name(lang),
                  style: context.text.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Icon(
                      LucideIcons.mapPin,
                      size: 16,
                      color: context.palette.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.xxs),
                    Expanded(
                      child: Text(
                        item.locationLabel,
                        style: context.text.bodySmall,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                if (item.reasonSource != null)
                  Text(
                    item.reasonSource == 'gemini'
                        ? context.l10n.suggestionsAi
                        : context.l10n.suggestionsLocal,
                    style: context.text.bodySmall,
                  ),
                Text(item.reason, style: context.text.bodyMedium),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    PopupMenuButton<bool>(
                      tooltip: context.l10n.suggestionsMore,
                      icon: const Icon(LucideIcons.ellipsis),
                      onSelected: (save) => save ? onBookmark() : onDetails(),
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: true,
                          child: Text(
                            place.isBookmarked
                                ? context.l10n.bookmarkRemove
                                : context.l10n.bookmarkAdd,
                          ),
                        ),
                        PopupMenuItem(
                          value: false,
                          child: Text(context.l10n.suggestionsViewDetails),
                        ),
                      ],
                    ),
                    Expanded(
                      child: FilledButton(
                        onPressed: onDetails,
                        child: Text(context.l10n.suggestionsViewDetails),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
