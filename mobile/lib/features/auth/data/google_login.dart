import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'firebase_options.dart';

bool get supportsGoogleLogin =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.android);

Future<void>? _initialization;
Future<void> _initialize() async {
  final ios = defaultTargetPlatform == TargetPlatform.iOS;
  await Firebase.initializeApp(options: ios ? iosOptions : androidOptions);
  await GoogleSignIn.instance.initialize(
    clientId: ios ? iosOptions.iosClientId : null,
    serverClientId: googleWebClientId,
  );
}

/// Firebase proves identity once. Only the API session is kept after login.
Future<String?> googleToken() async {
  try {
    await (_initialization ??= _initialize());
  } catch (_) {
    _initialization = null;
    rethrow;
  }
  try {
    final account = await GoogleSignIn.instance.authenticate();
    final credential = GoogleAuthProvider.credential(
      idToken: account.authentication.idToken,
    );
    final result = await FirebaseAuth.instance.signInWithCredential(credential);
    try {
      final token = await result.user?.getIdToken();
      if (token == null) throw StateError('Missing Firebase identity');
      return token;
    } finally {
      await FirebaseAuth.instance.signOut();
    }
  } on GoogleSignInException catch (e) {
    if (e.code == GoogleSignInExceptionCode.canceled) return null;
    rethrow;
  } finally {
    await GoogleSignIn.instance.signOut();
  }
}
