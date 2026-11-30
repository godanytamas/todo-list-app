import 'package:flutter_test/flutter_test.dart';
import 'package:alpha_todo/features/tasks/presentation/widgets/task_editor_sheet.dart';
import 'package:alpha_todo/features/update/application/required_update.dart';

void main() {
  test('verzió összehasonlítás', () {
    expect(compareVersions('1.2.10', '1.2.9'), 1);
    expect(compareVersions('1.2.0+15', '1.2'), 0);
    expect(compareVersions('1.0.0', '1.1.0'), -1);
  });

  test('időválasztó alapértéke: most, 5 percre felkerekítve', () {
    TimeOfDayLike t(int h, int m) {
      final r = defaultPickerTime(DateTime(2026, 11, 30, h, m));
      return (r.hour, r.minute);
    }

    expect(t(13, 33), (13, 35));
    expect(t(13, 35), (13, 35));
    expect(t(13, 56), (14, 0));
    expect(t(23, 58), (0, 0));
  });
}

typedef TimeOfDayLike = (int, int);
