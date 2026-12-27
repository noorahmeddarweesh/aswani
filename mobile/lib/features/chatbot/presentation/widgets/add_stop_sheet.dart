import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/responsive/window_size.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../places/domain/entities/place.dart';
import '../../../places/presentation/viewmodels/explore_view_model.dart';

class AddStopSheet extends ConsumerWidget {
  const AddStopSheet({super.key, required this.onPlaceSelected});

  final Future<String?> Function(Place place) onPlaceSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(explorePlacesProvider);
    return SafeArea(
      child: MaxWidthBox(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen,
            AppSpacing.md,
            AppSpacing.screen,
            AppSpacing.xxl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.l10n.tripPlanAddStopTitle,
                style: context.text.titleLarge,
              ),
              const SizedBox(height: AppSpacing.md),
              switch (async) {
                AsyncData(:final value) =>
                  value.isEmpty
                      ? EmptyState(message: context.l10n.tripPlanNoPlaces)
                      : ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 420),
                          child: ListView.separated(
                            shrinkWrap: true,
                            itemCount: value.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: AppSpacing.xs),
                            itemBuilder: (_, index) {
                              final place = value[index];
                              return InkWell(
                                onTap: () async {
                                  final error = await onPlaceSelected(place);
                                  if (context.mounted && error == null) {
                                    Navigator.of(context).pop();
                                  }
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: AppSpacing.xs,
                                  ),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: 72,
                                        height: 72,
                                        child: AppImage(
                                          place.imagePath,
                                          placeName: place.nameEn,
                                          placeId: place.id,
                                          borderRadius: AppRadii.mdAll,
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.md),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              place.name(
                                                Localizations.localeOf(context)
                                                    .languageCode,
                                              ),
                                              style: context.text.titleMedium,
                                            ),
                                            Text(
                                              place.city(
                                                Localizations.localeOf(context)
                                                    .languageCode,
                                              ),
                                              style: context.text.bodySmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                AsyncError() => ErrorState(
                  message: context.l10n.errorUnknown,
                  onRetry: () => ref.invalidate(explorePlacesProvider),
                ),
                _ => const Padding(
                  padding: EdgeInsets.all(AppSpacing.xl),
                  child: Center(child: CircularProgressIndicator()),
                ),
              },
            ],
          ),
        ),
      ),
    );
  }
}
