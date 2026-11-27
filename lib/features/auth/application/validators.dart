import '../../../core/l10n/l10n.dart';

/// Űrlap-validátorok (lokalizált hibaüzenettel).
class Validators {
  const Validators(this.l10n);

  final AppLocalizations l10n;

  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  String? email(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return l10n.valEmailEmpty;
    if (!_email.hasMatch(value)) return l10n.valEmailInvalid;
    return null;
  }

  String? password(String? v) {
    if (v == null || v.isEmpty) return l10n.valPasswordEmpty;
    if (v.length < 6) return l10n.valPasswordShort;
    return null;
  }

  String? required(String? v, [String? message]) =>
      (v == null || v.trim().isEmpty) ? (message ?? l10n.valRequired) : null;
}
