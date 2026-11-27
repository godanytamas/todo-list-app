/// Űrlap-validátorok (UI-független).
abstract final class Validators {
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? email(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'Add meg az email-címed.';
    if (!_email.hasMatch(value)) return 'Érvénytelen email-cím.';
    return null;
  }

  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'Add meg a jelszót.';
    if (v.length < 6) return 'Legalább 6 karakter.';
    return null;
  }

  static String? required(String? v, [String message = 'Kötelező mező.']) =>
      (v == null || v.trim().isEmpty) ? message : null;
}
