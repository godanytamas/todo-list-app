import 'package:alpha_todo/core/widgets/rich_text_editor.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_quill/quill_delta.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a beillesztett szöveg nem örökli a félkövér környezetet', () {
    final c = plainPasteController(
      document: quill.Document.fromJson([
        {
          'insert': 'Félkövér',
          'attributes': {'bold': true, 'color': '#ff0000'},
        },
        {'insert': '\n'},
      ]),
      selection: const TextSelection.collapsed(offset: 8),
    );
    c.toggledStyle = c.toggledStyle.put(quill.Attribute.italic);
    insertPlainText(c, ' sima\r\nmásik sor');
    expect(
      c.document.toDelta(),
      Delta()
        ..insert('Félkövér', {'bold': true, 'color': '#ff0000'})
        ..insert(' sima\nmásik sor\n'),
    );
    expect(c.selection, const TextSelection.collapsed(offset: 8 + 15));
  });

  test('kijelölés cseréje és lista megtartása', () {
    final c = plainPasteController(
      document: quill.Document.fromJson([
        {'insert': 'Elem '},
        {
          'insert': 'régi',
          'attributes': {'italic': true},
        },
        {
          'insert': '\n',
          'attributes': {'list': 'bullet'},
        },
      ]),
      selection: const TextSelection(baseOffset: 5, extentOffset: 9),
    );
    insertPlainText(c, 'új');
    expect(
      c.document.toDelta(),
      Delta()
        ..insert('Elem új')
        ..insert('\n', {'list': 'bullet'}),
    );
  });

  testWidgets('Cmd+V / beillesztés: a vágólap sima szövege kerül be', (
    tester,
  ) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => call.method == 'Clipboard.getData'
          ? <String, dynamic>{'text': 'Beillesztve'}
          : null,
    );
    final c = plainPasteController(
      document: quill.Document.fromJson([
        {
          'insert': 'Cím',
          'attributes': {'underline': true},
        },
        {'insert': '\n'},
      ]),
      selection: const TextSelection.collapsed(offset: 3),
    );
    // ignore: experimental_member_use
    expect(await c.clipboardPaste(), isTrue);
    expect(
      c.document.toDelta(),
      Delta()
        ..insert('Cím', {'underline': true})
        ..insert('Beillesztve\n'),
    );
  });
}
