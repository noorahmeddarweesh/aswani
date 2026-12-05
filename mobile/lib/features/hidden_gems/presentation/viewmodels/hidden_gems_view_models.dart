import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/location/check_in.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/hidden_gem.dart';
import '../../hidden_gems_providers.dart';

T _value<T>(Result<T> result) => switch (result) {
  Success(:final value) => value,
  Error(:final failure) => throw failure,
};

String _codeOf(Failure f) => f.code == ErrorCodes.validation
    ? f.fieldErrors.values.firstOrNull ?? f.code
    : f.code;

final gemsHubProvider = FutureProvider.autoDispose<GemsHub>(
  (ref) async => _value(await ref.read(hiddenGemsRepositoryProvider).getHub()),
);

/// One gem through the hunt: clues, destination, check-in. Each action
/// returns an error code, or null.
class GemViewModel extends AsyncNotifier<HiddenGem> {
  GemViewModel(this.id);

  final String id;

  /// XP added by the check-in (shown once).
  int? lastAward;

  @override
  Future<HiddenGem> build() async =>
      _value(await ref.read(hiddenGemsRepositoryProvider).getGem(id));

  Future<String?> _apply(Future<Result<HiddenGem>> call) async {
    final result = await call;
    if (!ref.mounted) return null;
    switch (result) {
      case Success(:final value):
        state = AsyncData(value);
        ref.invalidate(gemsHubProvider);
        return null;
      case Error(:final failure):
        return _codeOf(failure);
    }
  }

  Future<String?> revealClue() =>
      _apply(ref.read(hiddenGemsRepositoryProvider).revealClue(id));

  Future<String?> revealDestination() =>
      _apply(ref.read(hiddenGemsRepositoryProvider).revealDestination(id));

  Future<String?> checkIn(CheckInProof proof) async {
    final result = await ref
        .read(hiddenGemsRepositoryProvider)
        .checkIn(id, proof);
    if (!ref.mounted) return null;
    switch (result) {
      case Success(:final value):
        lastAward = value.xpAwarded;
        state = AsyncData(value.gem);
        ref.invalidate(gemsHubProvider);
        return null;
      case Error(:final failure):
        return _codeOf(failure);
    }
  }
}

final gemProvider = AsyncNotifierProvider.autoDispose
    .family<GemViewModel, HiddenGem, String>(GemViewModel.new);
