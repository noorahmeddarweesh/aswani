import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/result/result.dart';
import '../../../../core/session/session_controller.dart';
import '../../../../shared/state/submit_state.dart';
import '../../../../core/errors/failure.dart';
import '../../data/google_login.dart';
import '../../auth_providers.dart';
import '../../domain/entities/user.dart';

class SignInViewModel extends Notifier<SubmitState> {
  @override
  SubmitState build() => SubmitState.idle;

  Future<void> withGoogle() async {
    if (state.submitting) return;
    state = SubmitState.sending;
    try {
      final token = await ref.read(googleTokenProvider)();
      if (!ref.mounted) return;
      if (token == null) {
        state = SubmitState.idle;
        return;
      }
      final result = await ref.read(authRepositoryProvider).googleLogin(token);
      if (!ref.mounted) return;
      if (result case Error(:final failure)) {
        state = SubmitState(
          failure: failure.code == ErrorCodes.emailAlreadyExists
              ? const Failure(ErrorCodes.googleExisting)
              : failure,
        );
        return;
      }
      _complete(result);
    } catch (_) {
      if (ref.mounted) {
        state = const SubmitState(
          failure: Failure(ErrorCodes.googleUnavailable),
        );
      }
    }
  }

  Future<void> submit({
    required String identifier,
    required String password,
  }) async {
    if (state.submitting) return;
    state = SubmitState.sending;
    final result = await ref
        .read(authRepositoryProvider)
        .signIn(identifier: identifier.trim(), password: password);
    if (!ref.mounted) return;
    _complete(result);
  }

  void _complete(Result<User> result) {
    switch (result) {
      case Success(:final value):
        state = SubmitState.idle;
        ref.read(sessionProvider.notifier).signedIn(value.toSession());
      case Error(:final failure):
        state = SubmitState(failure: failure);
    }
  }
}

final googleTokenProvider = Provider((ref) => googleToken);

final signInViewModelProvider =
    NotifierProvider.autoDispose<SignInViewModel, SubmitState>(
      SignInViewModel.new,
    );

extension UserSession on User {
  Session toSession() => Session(
    userId: id,
    displayName: firstName,
    hasPreferences: hasPreferences,
    avatarUrl: avatarUrl,
  );
}
