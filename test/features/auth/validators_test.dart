import 'package:alpha_todo/core/l10n/l10n.dart';
import 'package:alpha_todo/features/auth/application/validators.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final hu = Validators(lookupAppLocalizations(const Locale('hu')));
  final en = Validators(lookupAppLocalizations(const Locale('en')));

  test('email validátor', () {
    expect(hu.email('a@b.hu'), isNull);
    expect(hu.email(''), 'Add meg az email-címed.');
    expect(en.email('nem-email'), 'Invalid email address.');
  });

  test('jelszó validátor', () {
    expect(hu.password('123456'), isNull);
    expect(en.password('123'), 'At least 6 characters.');
  });
}
