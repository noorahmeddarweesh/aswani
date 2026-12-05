import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/challenge.dart';
import '../../challenges_providers.dart';

T _value<T>(Result<T> result) => switch (result) {
  Success(:final value) => value,
  Error(:final failure) => throw failure,
};

/// Rewards claimed and XP claimed, over today's and this week's challenges.
({int claimed, int total, int xp}) challengeTotals(List<Challenge> all) => (
  claimed: all.where((c) => c.status == ChallengeStatus.claimed).length,
  total: all.length,
  xp: all
      .where((c) => c.status == ChallengeStatus.claimed)
      .fold(0, (sum, c) => sum + c.xp),
);

/// The list screen.
final challengesProvider = FutureProvider.autoDispose<List<Challenge>>(
  (ref) async =>
      _value(await ref.read(challengesRepositoryProvider).getChallenges()),
);

/// One challenge: start, log the action, claim. Each action returns an
/// error code, or null.
class ChallengeViewModel extends AsyncNotifier<Challenge> {
  ChallengeViewModel(this.id);

  final String id;

  /// XP added by the last claim (shown once on the claimed screen).
  int? lastAward;

  @override
  Future<Challenge> build() async =>
      _value(await ref.read(challengesRepositoryProvider).getChallenge(id));

  Future<String?> _run(Future<Result<Challenge>> Function() call) async {
    final result = await call();
    if (!ref.mounted) return null;
    switch (result) {
      case Success(:final value):
        state = AsyncData(value);
        ref.invalidate(challengesProvider);
        return null;
      case Error(:final failure):
        return _codeOf(failure);
    }
  }

  /// A 422 carries the field's own code (TOO_SHORT, INVALID...): the screen
  /// shows it under the field. Anything else is a screen-level code.
  static String _codeOf(Failure f) => f.code == ErrorCodes.validation
      ? f.fieldErrors.values.firstOrNull ?? f.code
      : f.code;

  Future<String?> start() =>
      _run(() => ref.read(challengesRepositoryProvider).start(id));

  /// Checks the proof here first (same rules as the server).
  Future<String?> log(ChallengeProof? proof) async {
    final challenge = state.value;
    if (challenge == null) return null;
    final problem = checkProof(challenge, proof);
    if (problem != null) return problem;
    return _run(
      () => ref.read(challengesRepositoryProvider).logProgress(id, proof!),
    );
  }

  Future<String?> claim() async {
    final result = await ref.read(challengesRepositoryProvider).claim(id);
    if (!ref.mounted) return null;
    switch (result) {
      case Success(:final value):
        lastAward = value.xpAwarded;
        state = AsyncData(value.challenge);
        ref.invalidate(challengesProvider);
        return null;
      case Error(:final failure):
        return _codeOf(failure);
    }
  }
}

final challengeProvider = AsyncNotifierProvider.autoDispose
    .family<ChallengeViewModel, Challenge, String>(ChallengeViewModel.new);
