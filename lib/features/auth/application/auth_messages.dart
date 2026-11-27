import 'package:firebase_kit/firebase_kit.dart';

/// A hitelesítési hibák felhasználóbarát, magyar szövege.
String authErrorMessage(Object error) {
  if (error is! AuthFailure) return 'Váratlan hiba történt. Próbáld újra.';
  return switch (error.code) {
    AuthFailureCode.invalidEmail => 'Érvénytelen email-cím.',
    AuthFailureCode.userDisabled => 'Ez a fiók le van tiltva.',
    AuthFailureCode.userNotFound ||
    AuthFailureCode.wrongCredentials =>
      'Hibás email-cím vagy jelszó.',
    AuthFailureCode.emailAlreadyInUse =>
      'Ezzel az email-címmel már regisztráltak.',
    AuthFailureCode.weakPassword =>
      'A jelszó túl gyenge (legalább 6 karakter kell).',
    AuthFailureCode.requiresRecentLogin =>
      'Biztonsági okból jelentkezz be újra, majd próbáld meg ismét.',
    AuthFailureCode.tooManyRequests =>
      'Túl sok próbálkozás. Várj egy kicsit, majd próbáld újra.',
    AuthFailureCode.network => 'Nincs internetkapcsolat.',
    AuthFailureCode.notSignedIn => 'Nem vagy bejelentkezve.',
    AuthFailureCode.unknown => error.message ?? 'Ismeretlen hiba történt.',
  };
}
