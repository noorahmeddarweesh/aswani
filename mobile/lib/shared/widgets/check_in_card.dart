import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/errors/error_messages.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/location/check_in.dart';
import '../../core/location/location_service.dart';
import '../../core/theme/app_spacing.dart';
import '../extensions/context_x.dart';
import 'motion.dart';

enum _Method { gps, code }

/// "Check in": prove the visit with the phone's position (within the area's
/// radius) or the code shown at the place. [onConfirm] sends the proof and
/// returns an error code, or null when the check-in worked.
class CheckInCard extends ConsumerStatefulWidget {
  const CheckInCard({super.key, required this.area, required this.onConfirm});

  final CheckInArea area;
  final Future<String?> Function(CheckInProof proof) onConfirm;

  @override
  ConsumerState<CheckInCard> createState() => _CheckInCardState();
}

class _CheckInCardState extends ConsumerState<CheckInCard> {
  final _code = TextEditingController();
  _Method _method = _Method.gps;
  bool _locating = false;
  bool _sending = false;
  LocationResult? _location;
  bool _codeOk = false;
  String? _codeError;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  bool get _near => switch (_location) {
    LocationFix(:final point) => widget.area.contains(point),
    _ => false,
  };

  CheckInProof? get _proof => switch (_method) {
    _Method.gps => switch (_location) {
      LocationFix(:final point, :final accuracyMeters) when _near => GpsCheckIn(
        point,
        accuracyMeters: accuracyMeters,
      ),
      _ => null,
    },
    _Method.code =>
      _codeOk ? CodeCheckIn(CheckInRules.normalize(_code.text)) : null,
  };

  Future<void> _locate() async {
    setState(() => _locating = true);
    final result = await ref.read(locationServiceProvider).current();
    if (!mounted) return;
    setState(() {
      _locating = false;
      _location = result;
    });
  }

  void _checkCode() {
    final problem = CheckInRules.checkCode(_code.text);
    setState(() {
      _codeOk = problem == null;
      _codeError = switch (problem) {
        'REQUIRED' => context.l10n.checkInCodeRequired,
        'INVALID' => context.l10n.checkInCodeInvalid,
        _ => null,
      };
    });
  }

  Future<void> _confirm() async {
    final proof = _proof;
    if (proof == null || _sending) return;
    setState(() => _sending = true);
    final error = await widget.onConfirm(proof);
    if (!mounted) return;
    setState(() => _sending = false);
    if (error == null) {
      Haptics.confirm();
      return;
    }
    switch (error) {
      case 'TOO_FAR':
        setState(() => _location = null);
        _snack(context.l10n.checkInTooFarServer);
      case 'INVALID' || 'REQUIRED':
        setState(() {
          _codeOk = false;
          _codeError = context.l10n.checkInCodeWrong;
        });
      default:
        _snack(context.l10n.errorFor(error));
    }
  }

  /// Light grey with navy text, as in the designs.
  static ButtonStyle _secondary(BuildContext context) => FilledButton.styleFrom(
    minimumSize: const Size.fromHeight(AppSpacing.buttonHeight),
    backgroundColor: context.palette.surfaceMuted,
    foregroundColor: context.colors.primary,
  );

  void _snack(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final proof = _proof;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: AppRadii.xlAll,
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.checkInTitle, style: context.text.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(l10n.checkInBody, style: context.text.bodyMedium),
          const SizedBox(height: AppSpacing.md),
          SegmentedButton<_Method>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: _Method.gps, label: Text(l10n.checkInGps)),
              ButtonSegment(value: _Method.code, label: Text(l10n.checkInCode)),
            ],
            selected: {_method},
            onSelectionChanged: (s) {
              Haptics.selection();
              setState(() => _method = s.first);
            },
          ),
          const SizedBox(height: AppSpacing.md),
          if (_method == _Method.gps) ...[
            FilledButton(
              style: _secondary(context),
              onPressed: _locating ? null : _locate,
              child: _locating
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.checkInLocate),
            ),
            if (_location case final result?) ...[
              const SizedBox(height: AppSpacing.sm),
              _LocationNote(result: result, area: widget.area),
            ],
          ] else ...[
            TextField(
              controller: _code,
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              onChanged: (_) {
                if (_codeOk || _codeError != null) {
                  setState(() {
                    _codeOk = false;
                    _codeError = null;
                  });
                }
              },
              onSubmitted: (_) => _checkCode(),
              decoration: InputDecoration(
                labelText: l10n.checkInCodeLabel,
                hintText: 'SYENU-PHILAE',
                helperText: _codeOk ? l10n.checkInCodeOk : l10n.checkInCodeHint,
                helperMaxLines: 2,
                errorText: _codeError,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            FilledButton(
              style: _secondary(context),
              onPressed: _checkCode,
              child: Text(l10n.checkInCheckCode),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(AppSpacing.buttonHeight),
            ),
            onPressed: proof == null || _sending ? null : _confirm,
            icon: _sending
                ? SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: context.colors.onPrimary,
                    ),
                  )
                : const Icon(LucideIcons.footprints),
            label: Text(l10n.checkInConfirm),
          ),
        ],
      ),
    );
  }
}

class _LocationNote extends StatelessWidget {
  const _LocationNote({required this.result, required this.area});

  final LocationResult result;
  final CheckInArea area;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final (text, ok) = switch (result) {
      LocationFix(:final point) when area.contains(point) => (
        l10n.checkInNear(_distance(l10n, area.distanceTo(point))),
        true,
      ),
      LocationFix(:final point) => (
        l10n.checkInFar(
          _distance(l10n, area.distanceTo(point)),
          area.radiusMeters.round(),
        ),
        false,
      ),
      LocationUnavailable(:final problem) => (
        switch (problem) {
          LocationProblem.off => l10n.checkInLocationOff,
          LocationProblem.denied => l10n.checkInLocationDenied,
          LocationProblem.timeout => l10n.checkInLocationTimeout,
          LocationProblem.unsupported => l10n.checkInLocationUnsupported,
        },
        false,
      ),
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: ok ? palette.successTint : palette.surfaceMuted,
          borderRadius: AppRadii.mdAll,
        ),
        child: Row(
          children: [
            Icon(
              ok ? LucideIcons.circleCheck : LucideIcons.info,
              size: 18,
              color: ok ? palette.success : palette.textSecondary,
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(child: Text(text, style: context.text.bodySmall)),
          ],
        ),
      ),
    );
  }

  static String _distance(AppLocalizations l10n, double meters) => meters < 1000
      ? l10n.distanceMeters(meters.round())
      : l10n.distanceKm((meters / 1000).toStringAsFixed(1));
}
