import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../places/places_routes.dart';
import '../../domain/entities/itinerary.dart';

class TripStopCard extends StatelessWidget {
  const TripStopCard({
    super.key,
    required this.stop,
    required this.editing,
    required this.onReplace,
    required this.onDelete,
  });

  final ItineraryStop stop;
  final bool editing;
  final VoidCallback onReplace;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.push(PlacesRoutes.place(stop.placeId)),
      borderRadius: AppRadii.lgAll,
      child: Container(
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: AppRadii.lgAll,
          border: Border.all(color: context.palette.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          stop.suggestedTime,
                          style: context.text.bodySmall?.copyWith(
                            color: context.palette.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          stop.name,
                          style: context.text.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Row(
                          children: [
                            Icon(
                              LucideIcons.mapPin,
                              size: 14,
                              color: context.palette.textSecondary,
                            ),
                            const SizedBox(width: AppSpacing.xxs),
                            Expanded(
                              child: Text(
                                stop.locationLabel,
                                style: context.text.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  SizedBox(
                    width: 92,
                    height: 92,
                    child: AppImage(
                      stop.image,
                      placeName: stop.name,
                      placeId: stop.placeId,
                      borderRadius: AppRadii.mdAll,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(stop.description, style: context.text.bodyMedium),
              if (editing)
                Wrap(
                  alignment: WrapAlignment.end,
                  children: [
                    TextButton(
                      onPressed: onReplace,
                      child: Text(context.l10n.tripPlanReplace),
                    ),
                    TextButton(
                      onPressed: onDelete,
                      child: Text(context.l10n.tripPlanDelete),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
