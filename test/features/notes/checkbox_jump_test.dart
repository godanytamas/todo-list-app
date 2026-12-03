import 'package:alpha_todo/core/widgets/rich_text_editor.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('pipáláskor nem ugrik a sor', (tester) async {
    final controller = quill.QuillController(
      document: quill.Document.fromJson([
        {'insert': 'Első'},
        {
          'insert': '\n',
          'attributes': {'list': 'unchecked'},
        },
        {'insert': 'Második'},
        {
          'insert': '\n',
          'attributes': {'list': 'unchecked'},
        },
        {'insert': 'Harmadik'},
        {
          'insert': '\n',
          'attributes': {'list': 'unchecked'},
        },
      ]),
      selection: const TextSelection.collapsed(offset: 0),
    );
    final key = GlobalKey<quill.EditorState>();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          quill.FlutterQuillLocalizations.delegate,
        ],
        home: Scaffold(
          body: RichTextEditor(
            editorStateKey: key,
            controller: controller,
            focusNode: FocusNode(),
            scrollController: ScrollController(),
            placeholder: '',
            expands: true,
          ),
        ),
      ),
    );
    await tester.pump();
    List<double> ys() {
      final e = key.currentState!.renderEditor;
      return [
        for (final o in [1, 7, 14])
          e
              .localToGlobal(
                e
                    .getEndpointsForSelection(
                      TextSelection.collapsed(offset: o),
                    )
                    .first
                    .point,
              )
              .dy,
      ];
    }

    List<Rect> boxes() => [
      for (final el in find.byType(quill.QuillCheckboxPoint).evaluate())
        tester.getRect(find.byWidget(el.widget)),
    ];
    final before = ys();
    final cbBefore = boxes();
    controller.formatText(6, 0, quill.Attribute.checked);
    await tester.pumpAndSettle();
    final after = ys();
    final cbAfter = boxes();
    expect(after, before);
    expect(cbAfter, cbBefore);
  });
}
