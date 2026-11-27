import 'package:firebase_kit/firebase_kit.dart';

import '../../../core/l10n/l10n.dart';

/// A hitelesítési hibák felhasználóbarát, lokalizált szövege.
String authErrorMessage(Object error, AppLocalizations l10n) {
  if (error is! AuthFailure) return l10n.errUnexpected;
  return switch (error.code) {
    AuthFailureCode.invalidEmail => l10n.errInvalidEmail,
    AuthFailureCode.userDisabled => l10n.errUserDisabled,
    AuthFailureCode.userNotFound ||
    AuthFailureCode.wrongCredentials => l10n.errWrongCredentials,
    AuthFailureCode.emailAlreadyInUse => l10n.errEmailInUse,
    AuthFailureCode.weakPassword => l10n.errWeakPassword,
    AuthFailureCode.requiresRecentLogin => l10n.errRecentLogin,
    AuthFailureCode.tooManyRequests => l10n.errTooManyRequests,
    AuthFailureCode.network => l10n.errNetwork,
    AuthFailureCode.notSignedIn => l10n.errNotSignedIn,
    AuthFailureCode.unknown => error.message ?? l10n.errUnknown,
  };
}
