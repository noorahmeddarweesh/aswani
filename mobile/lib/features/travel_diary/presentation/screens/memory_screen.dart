import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/responsive/window_size.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/utils/dates.dart';
import '../../../../shared/utils/share.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../../shared/widgets/circle_icon_button.dart';
import '../../../../shared/widgets/confirm_sheet.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../domain/entities/memory.dart';
import '../../travel_diary_routes.dart';
import '../viewmodels/travel_diary_view_models.dart';
import '../widgets/memory_widgets.dart';

/// One memory: its photos, story, and Edit / Share / Delete.
class MemoryScreen extends ConsumerWidget {
  const MemoryScreen({super.key, required this.memoryId});

  final String memoryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final async = ref.watch(memoryProvider(memoryId));
    return Scaffold(
      appBar: AppTopBar(
        title: l10n.diaryTitle,
        trailing: CircleIconButton(
          icon: LucideIcons.plus,
          tooltip: l10n.diaryCreate,
          onPressed: () => context.push(TravelDiaryRoutes.create),
        ),
      ),
      body: SafeArea(
        top: false,
        child: MaxWidthBox(
          child: switch (async) {
            AsyncData(:final value) => _Body(memory: value),
            AsyncError(:final error) => ErrorState(
              message: l10n.errorFor(
                error is Failure ? error.code : ErrorCodes.unknown,
              ),
              onRetry: () => ref.invalidate(memoryProvider(memoryId)),
            ),
            _ => const Padding(
              padding: AppSpacing.screenPadding,
              child: Column(
                children: [
                  SkeletonBox(height: 360),
                  SizedBox(height: AppSpacing.lg),
                  SkeletonBox(height: 80),
                ],
              ),
            ),
          },
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.memory});

  final Memory memory;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final ok = await showConfirmSheet(
      context,
      title: l10n.memoryDeleteTitle,
      message: l10n.memoryDeleteBody,
      confirmLabel: l10n.memoryDelete,
      icon: LucideIcons.trash2,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    final error = await ref.read(diaryActionsProvider).delete(memory.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            error == null ? l10n.memoryDeleted : l10n.errorFor(error),
          ),
        ),
      );
    if (error == null) {
      context.canPop() ? context.pop() : context.go(TravelDiaryRoutes.diary);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final palette = context.palette;
    final m = memory;
    final day = formatDay(context, m.visitedOn);
    // Other memories within three days of this one.
    final journey = [
      for (final other in ref.watch(diaryProvider).value?.items ?? <Memory>[])
        if (other.id != m.id &&
            other.visitedOn.difference(m.visitedOn).inDays.abs() <= 3)
          other,
    ].take(3);

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.xs,
        AppSpacing.screen,
        AppSpacing.xxl,
      ),
      children: [
        if (m.photos.isNotEmpty) _Photos(photos: m.photos, title: m.title),
        const SizedBox(height: AppSpacing.lg),
        Text(
          day,
          style: context.text.labelLarge?.copyWith(color: palette.link),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(m.title, style: context.text.displaySmall),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Icon(LucideIcons.mapPin, size: 18, color: palette.textSecondary),
            const SizedBox(width: AppSpacing.xxs),
            Expanded(child: Text(m.placeName, style: context.text.bodyMedium)),
          ],
        ),
        if (m.tags.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final t in m.tags)
                Chip(label: Text(memoryTagLabel(l10n, t))),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        const Divider(height: 1),
        Row(
          children: [
            _Action(
              icon: LucideIcons.pencil,
              label: l10n.memoryEdit,
              onTap: () => context.push(TravelDiaryRoutes.edit(m.id)),
            ),
            _Action(
              icon: LucideIcons.share2,
              label: l10n.memoryShare,
              onTap: () => shareText(
                [
                  m.title,
                  '${m.placeName} · $day',
                  if (m.story.isNotEmpty) '\n${m.story}',
                ].join('\n'),
              ),
            ),
            _Action(
              icon: LucideIcons.trash2,
              label: l10n.memoryDelete,
              onTap: () => _delete(context, ref),
            ),
          ],
        ),
        const Divider(height: 1),
        if (m.story.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(
            m.story,
            style: context.text.bodyLarge?.copyWith(
              color: palette.ink,
              height: 1.7,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: palette.selectedTint,
            borderRadius: AppRadii.xlAll,
          ),
          child: Row(
            children: [
              Icon(LucideIcons.lock, color: palette.link),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(l10n.memoryOnlyYou, style: context.text.bodySmall),
              ),
            ],
          ),
        ),
        if (journey.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          SectionHeader(title: l10n.memorySameJourney),
          const SizedBox(height: AppSpacing.md),
          for (final other in journey) ...[
            MemoryCard(
              key: ValueKey(other.id),
              memory: other,
              onTap: () =>
                  context.pushReplacement(TravelDiaryRoutes.memory(other.id)),
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
        ],
      ],
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: TextButton.icon(
      style: TextButton.styleFrom(
        minimumSize: const Size.fromHeight(AppSpacing.minTouchTarget + 8),
        foregroundColor: context.colors.primary,
      ),
      onPressed: onTap,
      icon: Icon(icon, size: 20),
      label: Text(label),
    ),
  );
}

/// Swipeable photos with a peek of the next one, and dots.
class _Photos extends StatefulWidget {
  const _Photos({required this.photos, required this.title});

  final List<String> photos;
  final String title;

  @override
  State<_Photos> createState() => _PhotosState();
}

class _PhotosState extends State<_Photos> {
  final _controller = PageController(viewportFraction: 0.94);
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.photos;
    const shape = BorderRadiusDirectional.only(
      topStart: Radius.circular(56),
      topEnd: Radius.circular(AppRadii.xl),
      bottomStart: Radius.circular(AppRadii.xl),
      bottomEnd: Radius.circular(AppRadii.xl),
    );
    return Column(
      children: [
        SizedBox(
          height: 360,
          child: PageView.builder(
            controller: _controller,
            padEnds: false,
            itemCount: photos.length,
            onPageChanged: (p) => setState(() => _page = p),
            itemBuilder: (context, i) => Padding(
              padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
              child: ClipRRect(
                borderRadius: shape.resolve(Directionality.of(context)),
                child: AppImage(
                  photos[i],
                  semanticLabel: '${widget.title} (${i + 1}/${photos.length})',
                ),
              ),
            ),
          ),
        ),
        if (photos.length > 1) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < photos.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _page ? 18 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: i == _page
                        ? context.colors.primary
                        : context.palette.border,
                    borderRadius: AppRadii.pillAll,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
