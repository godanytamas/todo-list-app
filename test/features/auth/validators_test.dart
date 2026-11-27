import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/features/auth/application/validators.dart';

void main() {
  test('email validátor', () {
    expect(Validators.email('a@b.hu'), isNull);
    expect(Validators.email(''), isNotNull);
    expect(Validators.email('nem-email'), isNotNull);
  });

  test('jelszó validátor', () {
    expect(Validators.password('123456'), isNull);
    expect(Validators.password('123'), isNotNull);
  });
}
