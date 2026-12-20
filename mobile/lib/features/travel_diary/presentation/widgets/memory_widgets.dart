import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/utils/dates.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../domain/entities/memory.dart';

String memoryTagLabel(AppLocalizations l10n, MemoryTag t) => switch (t) {
  MemoryTag.nile => l10n.memoryTagNile,
  MemoryTag.culture => l10n.memoryTagCulture,
  MemoryTag.history => l10n.memoryTagHistory,
  MemoryTag.slowMoments => l10n.memoryTagSlow,
};

/// Places offered while typing "Visited place" (any name is fine too).
const List<(String, String)> kAswanPlaces = [
  ('Philae Temple', 'معبد فيلة'),
  ('Nubian Museum', 'متحف النوبة'),
  ('Elephantine Island', 'جزيرة إلفنتين'),
  ("Kitchener's Island", 'جزيرة النباتات'),
  ('Nubian Village, Aswan', 'القرية النوبية، أسوان'),
  ('Gharb Soheil', 'غرب سهيل'),
  ('The Nile, Aswan', 'النيل، أسوان'),
  ('Aswan Corniche', 'كورنيش أسوان'),
  ('Aswan Souq', 'سوق أسوان'),
  ('Kom Ombo Temple', 'معبد كوم أمبو'),
  ('Unfinished Obelisk', 'المسلة الناقصة'),
  ('Aswan High Dam', 'السد العالي'),
  ('Abu Simbel', 'أبو سمبل'),
];

/// The small white pill on a photo ("Private", "2 photos").
class PhotoPill extends StatelessWidget {
  const PhotoPill({super.key, required this.icon, this.label, this.tooltip});

  final IconData icon;
  final String? label;
  final String? tooltip;

  @override
  Widget build(BuildContext context) => Semantics(
    label: tooltip ?? label,
    excludeSemantics: true,
    child: Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs + 2,
      ),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: AppRadii.pillAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: context.colors.primary),
          if (label != null) ...[
            const SizedBox(width: AppSpacing.xxs),
            Text(label!, style: context.text.labelMedium),
          ],
        ],
      ),
    ),
  );
}

/// Date, title and place, under or beside the photo.
class _MemoryText extends StatelessWidget {
  const _MemoryText({required this.memory, this.big = false});

  final Memory memory;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          formatDay(context, memory.visitedOn),
          style: context.text.bodySmall?.copyWith(color: palette.link),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          memory.title,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: (big ? context.text.headlineSmall : context.text.titleLarge)
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Row(
          children: [
            Icon(LucideIcons.mapPin, size: 16, color: palette.textSecondary),
            const SizedBox(width: AppSpacing.xxs),
            Expanded(
              child: Text(
                memory.placeName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.bodyMedium,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The big card: the cover photo with its pills, then the text.
class MemoryCard extends StatelessWidget {
  const MemoryCard({super.key, required this.memory, required this.onTap});

  final Memory memory;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const shape = BorderRadiusDirectional.only(
      topStart: Radius.circular(56),
      topEnd: Radius.circular(AppRadii.xl),
      bottomStart: Radius.circular(AppRadii.xl),
      bottomEnd: Radius.circular(AppRadii.xl),
    );
    return Semantics(
      button: true,
      label:
          '${memory.title}, ${memory.placeName}, '
          '${formatDay(context, memory.visitedOn)}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.xlAll,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1.18,
              child: ClipRRect(
                borderRadius: shape.resolve(Directionality.of(context)),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (memory.cover case final cover?)
                      AppImage(cover)
                    else
                      ColoredBox(color: context.palette.surfaceMuted),
                    PositionedDirectional(
                      top: AppSpacing.md,
                      start: AppSpacing.md,
                      child: PhotoPill(
                        icon: LucideIcons.lock,
                        label: l10n.diaryPrivate,
                      ),
                    ),
                    if (memory.photos.isNotEmpty)
                      PositionedDirectional(
                        top: AppSpacing.md,
                        end: AppSpacing.md,
                        child: PhotoPill(
                          icon: LucideIcons.camera,
                          label: '${memory.photos.length}',
                          tooltip: l10n.diaryPhotoCount(memory.photos.length),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _MemoryText(memory: memory, big: true),
          ],
        ),
      ),
    );
  }
}

/// The compact row: a square photo and the text beside it.
class MemoryRow extends StatelessWidget {
  const MemoryRow({super.key, required this.memory, required this.onTap});

  final Memory memory;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label:
          '${memory.title}, ${memory.placeName}, '
          '${formatDay(context, memory.visitedOn)}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.lgAll,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Row(
            children: [
              SizedBox(
                width: 132,
                height: 152,
                child: ClipRRect(
                  borderRadius: AppRadii.xlAll,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (memory.cover case final cover?)
                        AppImage(cover)
                      else
                        ColoredBox(color: context.palette.surfaceMuted),
                      if (memory.photos.isNotEmpty)
                        PositionedDirectional(
                          top: AppSpacing.xs,
                          end: AppSpacing.xs,
                          child: PhotoPill(
                            icon: LucideIcons.camera,
                            label: '${memory.photos.length}',
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: _MemoryText(memory: memory)),
            ],
          ),
        ),
      ),
    );
  }
}

/// When editing: the memory's photos, each with a remove button.
class KeptMemoryPhotos extends StatelessWidget {
  const KeptMemoryPhotos({
    super.key,
    required this.photos,
    required this.onRemove,
  });

  final List<String> photos;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    final remove = MaterialLocalizations.of(context).deleteButtonTooltip;
    return SizedBox(
      height: 96,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: photos.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
        itemBuilder: (context, i) => SizedBox.square(
          dimension: 96,
          child: Stack(
            fit: StackFit.expand,
            children: [
              AppImage(photos[i], borderRadius: AppRadii.mdAll),
              PositionedDirectional(
                top: 2,
                end: 2,
                child: IconButton.filledTonal(
                  visualDensity: VisualDensity.compact,
                  tooltip: '$remove ${i + 1}',
                  iconSize: 16,
                  onPressed: () => onRemove(photos[i]),
                  icon: const Icon(LucideIcons.x),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
