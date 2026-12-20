import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/responsive/window_size.dart';
import '../../../../core/session/session_controller.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../../shared/widgets/circle_icon_button.dart';
import '../../../../shared/widgets/eyebrow.dart';
import '../../../../shared/widgets/motion.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../../shared/widgets/user_avatar.dart';
import '../../domain/entities/memory.dart';
import '../../travel_diary_routes.dart';
import '../viewmodels/travel_diary_view_models.dart';
import '../widgets/memory_widgets.dart';

/// "+" > Travel Diary: "Your Aswan story, one memory at a time."
class TravelDiaryScreen extends ConsumerStatefulWidget {
  const TravelDiaryScreen({super.key});

  @override
  ConsumerState<TravelDiaryScreen> createState() => _TravelDiaryScreenState();
}

class _TravelDiaryScreenState extends ConsumerState<TravelDiaryScreen> {
  bool _album = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final session = ref.watch(sessionProvider);
    final firstName = (session?.displayName ?? '').trim().split(' ').first;
    final list = ref.watch(diaryProvider);
    final summary = ref.watch(diarySummaryProvider).value;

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
          child: NotificationListener<ScrollNotification>(
            onNotification: (n) {
              if (n.metrics.extentAfter < 400) {
                ref.read(diaryProvider.notifier).loadMore();
              }
              return false;
            },
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(diarySummaryProvider);
                await ref.refresh(diaryProvider.future).then((_) {});
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.xs,
                  AppSpacing.screen,
                  AppSpacing.xxl,
                ),
                children: [
                  Row(
                    children: [
                      UserAvatar(
                        name: session?.displayName ?? '',
                        imageUrl: session?.avatarUrl,
                        size: 44,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          l10n.diaryJournalOf(firstName),
                          style: context.text.bodyMedium,
                        ),
                      ),
                      Tooltip(
                        message: l10n.diaryOnlyYou,
                        child: Icon(LucideIcons.lock, color: palette.link),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Eyebrow(l10n.diaryEyebrow),
                  const SizedBox(height: AppSpacing.xs),
                  Text(l10n.diaryHeadline, style: context.text.displaySmall),
                  const SizedBox(height: AppSpacing.lg),
                  _Stats(summary: summary),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(
                        AppSpacing.buttonHeight,
                      ),
                    ),
                    onPressed: () => context.push(TravelDiaryRoutes.create),
                    icon: const Icon(LucideIcons.plus),
                    label: Text(l10n.diaryCreate),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _Tabs(
                    album: _album,
                    onChanged: (v) {
                      Haptics.selection();
                      setState(() => _album = v);
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ...switch (list) {
                    AsyncData(:final value) when value.items.isEmpty => [
                      EmptyState(
                        message:
                            '${l10n.diaryEmptyTitle}\n${l10n.diaryEmptyBody}',
                        icon: LucideIcons.bookOpen,
                      ),
                    ],
                    AsyncData(:final value) =>
                      _album
                          ? [_Album(memories: value.items)]
                          : _timeline(context, value.items),
                    AsyncError(:final error) => [
                      ErrorState(
                        message: l10n.errorFor(
                          error is Failure ? error.code : ErrorCodes.unknown,
                        ),
                        onRetry: () => ref.invalidate(diaryProvider),
                      ),
                    ],
                    _ => const [
                      SkeletonBox(height: 280),
                      SizedBox(height: AppSpacing.md),
                      SkeletonBox(height: 152),
                    ],
                  },
                  const SizedBox(height: AppSpacing.xl),
                  Text(l10n.diaryFooter, style: context.text.bodySmall),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _timeline(BuildContext context, List<Memory> items) {
    void open(Memory m) => context.push(TravelDiaryRoutes.memory(m.id));
    return [
      SectionHeader(title: context.l10n.diaryFromJournal),
      const SizedBox(height: AppSpacing.md),
      MemoryCard(
        key: ValueKey(items.first.id),
        memory: items.first,
        onTap: () => open(items.first),
      ),
      for (final m in items.skip(1)) ...[
        const Divider(height: AppSpacing.xl),
        MemoryRow(key: ValueKey(m.id), memory: m, onTap: () => open(m)),
      ],
    ];
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.summary});

  final DiarySummary? summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final s = summary;
    Widget cell(int? n, String label) => Expanded(
      child: Semantics(
        label: '$label: ${n ?? '–'}',
        excludeSemantics: true,
        child: Column(
          children: [
            Text(
              n == null ? '–' : '$n',
              style: context.text.headlineLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: context.palette.ink,
              ),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: context.text.bodySmall,
            ),
          ],
        ),
      ),
    );
    final divider = SizedBox(
      height: 56,
      child: VerticalDivider(color: context.palette.divider),
    );
    const shape = BorderRadiusDirectional.only(
      topStart: Radius.circular(AppRadii.xl),
      topEnd: Radius.circular(AppRadii.xl),
      bottomStart: Radius.circular(AppRadii.xl),
      bottomEnd: Radius.circular(56),
    );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      decoration: BoxDecoration(
        color: context.palette.surfaceMuted,
        borderRadius: shape.resolve(Directionality.of(context)),
      ),
      child: Row(
        children: [
          cell(s?.memories, l10n.diaryMemories),
          divider,
          cell(s?.places, l10n.diaryPlaces),
          divider,
          cell(s?.photos, l10n.diaryPhotos),
        ],
      ),
    );
  }
}

/// "Travel timeline" | "Photo album", underlined like the design.
class _Tabs extends StatelessWidget {
  const _Tabs({required this.album, required this.onChanged});

  final bool album;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget tab(bool value, IconData icon, String label) {
      final on = album == value;
      return Expanded(
        child: Semantics(
          selected: on,
          button: true,
          child: InkWell(
            onTap: () => onChanged(value),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: on
                        ? context.colors.primary
                        : context.palette.divider,
                    width: on ? 2 : 1,
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 20, color: context.colors.primary),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      label,
                      style: context.text.bodyLarge?.copyWith(
                        color: context.palette.ink,
                        fontWeight: on ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        tab(false, LucideIcons.list, l10n.diaryTimeline),
        const SizedBox(width: AppSpacing.md),
        tab(true, LucideIcons.layoutGrid, l10n.diaryAlbum),
      ],
    );
  }
}

class _Album extends StatelessWidget {
  const _Album({required this.memories});

  final List<Memory> memories;

  @override
  Widget build(BuildContext context) {
    final photos = [
      for (final m in memories)
        for (final p in m.photos) (m, p),
    ];
    if (photos.isEmpty) {
      return EmptyState(
        message: context.l10n.diaryAlbumEmpty,
        icon: LucideIcons.image,
      );
    }
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 3,
      mainAxisSpacing: AppSpacing.xs,
      crossAxisSpacing: AppSpacing.xs,
      children: [
        for (final (m, p) in photos)
          Semantics(
            button: true,
            label: m.title,
            excludeSemantics: true,
            child: InkWell(
              borderRadius: AppRadii.mdAll,
              onTap: () => context.push(TravelDiaryRoutes.memory(m.id)),
              child: AppImage(p, borderRadius: AppRadii.mdAll),
            ),
          ),
      ],
    );
  }
}
