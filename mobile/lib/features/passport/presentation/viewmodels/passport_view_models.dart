import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/location/check_in.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/passport.dart';
import '../../passport_providers.dart';

T _value<T>(Result<T> result) => switch (result) {
  Success(:final value) => value,
  Error(:final failure) => throw failure,
};

final passportSummaryProvider = FutureProvider.autoDispose<PassportSummary>(
  (ref) async =>
      _value(await ref.read(passportRepositoryProvider).getSummary()),
);

final stampsProvider = FutureProvider.autoDispose
    .family<List<Stamp>, StampCategory>(
      (ref, category) async => _value(
        await ref.read(passportRepositoryProvider).getStamps(category),
      ),
    );

final achievementsProvider = FutureProvider.autoDispose<List<Achievement>>(
  (ref) async =>
      _value(await ref.read(passportRepositoryProvider).getAchievements()),
);

/// One stamp and its check-in.
class StampViewModel extends AsyncNotifier<Stamp> {
  StampViewModel(this.id);

  final String id;

  /// The last successful check-in (XP and achievements to show once).
  StampCheckIn? lastCheckIn;

  @override
  Future<Stamp> build() async =>
      _value(await ref.read(passportRepositoryProvider).getStamp(id));

  /// Returns an error code (a field code such as `TOO_FAR` or `INVALID` for
  /// a 422), or null when the stamp was collected.
  Future<String?> checkIn(CheckInProof proof) async {
    final result = await ref
        .read(passportRepositoryProvider)
        .checkIn(id, proof);
    if (!ref.mounted) return null;
    switch (result) {
      case Success(:final value):
        lastCheckIn = value;
        state = AsyncData(value.stamp);
        ref
          ..invalidate(passportSummaryProvider)
          ..invalidate(stampsProvider(value.stamp.category))
          ..invalidate(achievementsProvider);
        return null;
      case Error(:final failure):
        return failure.code == ErrorCodes.validation
            ? failure.fieldErrors.values.firstOrNull ?? failure.code
            : failure.code;
    }
  }
}

final stampProvider = AsyncNotifierProvider.autoDispose
    .family<StampViewModel, Stamp, String>(StampViewModel.new);
