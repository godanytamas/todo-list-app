import 'package:firebase_auth/firebase_auth.dart';

/// A hitelesítési hibák egységes típusa.
enum AuthFailureCode {
  invalidEmail,
  userDisabled,
  userNotFound,
  wrongCredentials,
  emailAlreadyInUse,
  weakPassword,
  requiresRecentLogin,
  tooManyRequests,
  network,
  notSignedIn,
  unknown,
}

class AuthFailure implements Exception {
  const AuthFailure(this.code, [this.message]);

  factory AuthFailure.fromFirebase(FirebaseAuthException e) {
    final code = switch (e.code) {
      'invalid-email' => AuthFailureCode.invalidEmail,
      'user-disabled' => AuthFailureCode.userDisabled,
      'user-not-found' => AuthFailureCode.userNotFound,
      'wrong-password' ||
      'invalid-credential' ||
      'invalid-login-credentials' =>
        AuthFailureCode.wrongCredentials,
      'email-already-in-use' => AuthFailureCode.emailAlreadyInUse,
      'weak-password' => AuthFailureCode.weakPassword,
      'requires-recent-login' => AuthFailureCode.requiresRecentLogin,
      'too-many-requests' => AuthFailureCode.tooManyRequests,
      'network-request-failed' => AuthFailureCode.network,
      _ => AuthFailureCode.unknown,
    };
    return AuthFailure(code, e.message);
  }

  final AuthFailureCode code;
  final String? message;

  @override
  String toString() => 'AuthFailure($code, $message)';
}
