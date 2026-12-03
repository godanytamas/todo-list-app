import 'package:alpha_todo/core/widgets/rich_text_editor.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(WidgetTester tester, double width) async {
  final controller = quill.QuillController.basic();
  final focus = FocusNode();
  addTearDown(controller.dispose);
  addTearDown(focus.dispose);
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates:
          quill.FlutterQuillLocalizations.localizationsDelegates,
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: RichTextToolbar(controller: controller, focusNode: focus),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('asztali gépen nyilakkal görgethető az eszköztár', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await _pump(tester, 320);
    final back = find.byKey(const Key('richToolbarBack'));
    final forward = find.byKey(const Key('richToolbarForward'));
    expect(back, findsNothing);
    expect(forward, findsOneWidget);
    final scroll = tester
        .widget<SingleChildScrollView>(
          find.byKey(const Key('richToolbarScroll')),
        )
        .controller!;
    await tester.tap(forward);
    await tester.pumpAndSettle();
    expect(scroll.offset, greaterThan(0));
    expect(back, findsOneWidget);
    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(scroll.offset, 0);
    expect(back, findsNothing);
  });

  testWidgets('ha minden kifér, nincs nyíl', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    tester.view.physicalSize = const Size(2400, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pump(tester, 2400);
    expect(find.byKey(const Key('richToolbarForward')), findsNothing);
    expect(find.byKey(const Key('richToolbarBack')), findsNothing);
  });

  testWidgets('telefonon nincs nyíl, csak húzással görgethető', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await _pump(tester, 320);
    expect(find.byKey(const Key('richToolbarForward')), findsNothing);
  });
}
