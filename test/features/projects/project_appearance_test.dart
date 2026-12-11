import 'dart:convert';
import 'dart:typed_data';

import 'package:alpha_todo/features/projects/presentation/widgets/project_appearance.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const svg =
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 10 10">'
      '<rect width="10" height="10" fill="#f00"/></svg>';

  test('saját ikon kulcsa: csak png és svg', () {
    final bytes = Uint8List.fromList(utf8.encode(svg));
    final key = ProjectAppearance.customKey('logo.SVG', bytes)!;
    expect(key, startsWith('data:image/svg+xml;base64,'));
    expect(ProjectAppearance.isCustom(key), isTrue);
    expect(ProjectAppearance.customBytes(key), bytes);
    expect(ProjectAppearance.customKey('kep.jpg', bytes), isNull);
    expect(ProjectAppearance.isCustom('folder'), isFalse);
  });

  testWidgets('feltöltött svg ikon a projekt avatarjában', (tester) async {
    final key = ProjectAppearance.customKey(
      'logo.svg',
      Uint8List.fromList(utf8.encode(svg)),
    )!;
    await tester.pumpWidget(
      MaterialApp(
        home: ProjectAvatar(colorValue: 0xFF003049, iconKey: key),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SvgPicture), findsOneWidget);
    expect(find.byType(Icon), findsNothing);
  });
}
