import 'package:alpha_todo/core/widgets/rich_text_editor.dart';
import 'package:alpha_todo/features/notes/data/live/note_live_session.dart';
import 'package:alpha_todo/features/notes/presentation/widgets/live_presence.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a másik szerkesztő kurzora a szöveg helyén van (behúzással)', (
    tester,
  ) async {
    const text = 'ez egy sima szöveg';
    final controller = quill.QuillController(
      document: quill.Document()..insert(0, text),
      selection: const TextSelection.collapsed(offset: text.length),
    );
    final stateKey = GlobalKey<quill.EditorState>();
    final overlayKey = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          quill.FlutterQuillLocalizations.delegate,
        ],
        home: Scaffold(
          body: Stack(
            children: [
              Positioned.fill(
                child: RichTextEditor(
                  editorStateKey: stateKey,
                  controller: controller,
                  focusNode: FocusNode(),
                  scrollController: ScrollController(),
                  placeholder: '',
                  expands: true,
                  padding: const EdgeInsets.fromLTRB(60, 16, 60, 48),
                ),
              ),
              Positioned.fill(
                child: RemoteCursors(
                  key: overlayKey,
                  editorKey: stateKey,
                  people: const [
                    LivePresence(
                      uid: 'u',
                      name: 'Anna',
                      start: text.length,
                      end: text.length,
                    ),
                  ],
                  repaint: controller,
                  labelStyle: const TextStyle(fontSize: 10),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    final editor = stateKey.currentState!.renderEditor;
    // A szerkesztő saját kurzorának helye (ezt rajzolja a Quill is).
    final expected = editor.localToGlobal(
      editor
          .getEndpointsForSelection(
            const TextSelection.collapsed(offset: text.length),
          )
          .first
          .point,
    );
    final box =
        overlayKey.currentContext!.findRenderObject()! as RemoteCursorsBox;
    expect(box.debugCaretGlobals.single.dx, closeTo(expected.dx, 1));
  });
}
