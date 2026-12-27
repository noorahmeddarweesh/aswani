import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/responsive/window_size.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../chatbot_providers.dart';
import '../../domain/entities/itinerary.dart';
import '../viewmodels/itinerary_view_model.dart';
import '../widgets/add_stop_sheet.dart';
import '../widgets/trip_stop_card.dart';

class ItineraryScreen extends ConsumerStatefulWidget {
  const ItineraryScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<ItineraryScreen> createState() => _ItineraryScreenState();
}

class _ItineraryScreenState extends ConsumerState<ItineraryScreen> {
  bool _editing = false;

  @override
  Widget build(BuildContext context) {
    final provider = ref.watch(itineraryProvider(widget.id));
    final async = ref.watch(provider);
    final vm = ref.read(provider.notifier);

    return Scaffold(
      appBar: AppTopBar(title: context.l10n.tripPlanTitle),
      body: SafeArea(
        top: false,
        child: MaxWidthBox(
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
                    value.title,
                    style: context.text.headlineMedium?.copyWith(fontSize: 26),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    context.l10n.tripPlanSubtitle,
                    style: context.text.bodyMedium?.copyWith(
                      color: context.palette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () async {
                            final error = await vm.toggleSaved();
                            if (!context.mounted) return;
                            _handleAction(context, error);
                          },
                          icon: Icon(
                            value.isSaved
                                ? Icons.bookmark
                                : LucideIcons.bookmark,
                          ),
                          label: Text(
                            value.isSaved
                                ? context.l10n.tripPlanSaved
                                : context.l10n.tripPlanSave,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setState(() => _editing = !_editing),
                          child: Text(
                            _editing
                                ? context.l10n.done
                                : context.l10n.tripPlanEdit,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final error = await vm.regenerate();
                      if (!context.mounted) return;
                      _handleAction(context, error);
                    },
                    icon: const Icon(LucideIcons.refreshCw),
                    label: Text(context.l10n.tripPlanReplan),
                  ),
                  for (final day in value.days) ...[
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      context.l10n.tripPlanDay(day.day),
                      style: context.text.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    for (final period in StopPeriod.values) ...[
                      _PeriodSection(
                        editing: _editing,
                        title: _periodLabel(context, period),
                        stops: day.stops
                            .where((stop) => stop.period == period)
                            .toList(),
                        onReplace: (stop) async {
                          final error = await vm.replaceStop(stop.id);
                          if (!context.mounted) return;
                          _handleAction(context, error);
                        },
                        onDelete: (stop) async {
                          final error = await vm.deleteStop(stop.id);
                          if (!context.mounted) return;
                          _handleAction(context, error);
                        },
                        onAdd: () => _showAddStop(
                          context,
                          vm,
                          day: day.day,
                          period: period,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: context.palette.surfaceMuted,
                      borderRadius: AppRadii.lgAll,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          context.l10n.tripPlanRouteTitle,
                          style: context.text.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          context.l10n.tripPlanRouteSubtitle,
                          style: context.text.bodyMedium,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        FilledButton.icon(
                          onPressed: () => _openRoute(context, value),
                          icon: const Icon(LucideIcons.map),
                          label: Text(context.l10n.tripPlanRouteButton),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            AsyncError(:final error) => ErrorState(
              message: context.l10n.errorFor(
                error is Failure ? error.code : ErrorCodes.unknown,
              ),
              onRetry: vm.retry,
            ),
            _ => const Padding(
              padding: AppSpacing.screenPadding,
              child: Column(
                children: [
                  SkeletonBox(height: 80),
                  SizedBox(height: AppSpacing.lg),
                  SkeletonBox(height: 52),
                  SizedBox(height: AppSpacing.lg),
                  SkeletonBox(height: 280),
                ],
              ),
            ),
          },
        ),
      ),
    );
  }

  Future<void> _showAddStop(
    BuildContext context,
    ItineraryViewModel vm, {
    required int day,
    required StopPeriod period,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => AddStopSheet(
        onPlaceSelected: (place) async {
          final error = await vm.addStop(
            placeId: place.id,
            day: day,
            period: period,
          );
          if (context.mounted) _handleAction(context, error);
          return error;
        },
      ),
    );
  }

  void _handleAction(BuildContext context, String? error) {
    if (error == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.l10n.errorFor(error))));
  }

  Future<void> _openRoute(BuildContext context, Itinerary itinerary) async {
    final stops = [for (final day in itinerary.days) ...day.stops];
    if (stops.isEmpty) return;
    final origin = '${stops.first.latitude},${stops.first.longitude}';
    final destination = '${stops.last.latitude},${stops.last.longitude}';
    final waypoints = stops
        .skip(1)
        .take(stops.length > 2 ? stops.length - 2 : 0)
        .map((stop) => '${stop.latitude},${stop.longitude}')
        .join('|');
    final uri = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'origin': origin,
      'destination': destination,
      if (waypoints.isNotEmpty) 'waypoints': waypoints,
      'travelmode': 'driving',
    });
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(context.l10n.tripPlanMapError)));
    }
  }

  String _periodLabel(BuildContext context, StopPeriod period) =>
      switch (period) {
        StopPeriod.morning => context.l10n.tripPlanMorning,
        StopPeriod.afternoon => context.l10n.tripPlanAfternoon,
        StopPeriod.evening => context.l10n.tripPlanEvening,
      };
}

class _PeriodSection extends StatelessWidget {
  const _PeriodSection({
    required this.title,
    required this.stops,
    required this.editing,
    required this.onReplace,
    required this.onDelete,
    required this.onAdd,
  });

  final String title;
  final List<ItineraryStop> stops;
  final bool editing;
  final Future<void> Function(ItineraryStop stop) onReplace;
  final Future<void> Function(ItineraryStop stop) onDelete;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: context.palette.accentGold,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(title, style: context.text.titleMedium),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final stop in stops) ...[
          TripStopCard(
            editing: editing,
            stop: stop,
            onReplace: () => onReplace(stop),
            onDelete: () => onDelete(stop),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (editing)
          OutlinedButton(
            onPressed: onAdd,
            child: Text(context.l10n.tripPlanAddStop),
          ),
      ],
    );
  }
}
