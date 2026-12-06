import 'dart:convert';

import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/rich_text_editor.dart';

import '../../../../core/l10n/l10n.dart';

/// Formázható jegyzet: címsorok (H1–H6), bekezdés, félkövér, dőlt,
/// aláhúzott, link, felsorolás, számozott lista, kód.
///
/// A tartalmat Quill Delta JSON-ként tároljuk ([NotesController.deltaJson]),
/// mellette egyszerű szövegként is ([NotesController.plainText]).
class NotesController {
  NotesController({String? deltaJson, String plainText = ''})
    : quillController = _create(deltaJson, plainText);

  final quill.QuillController quillController;

  static quill.QuillController _create(String? deltaJson, String plainText) =>
      plainPasteController(document: _document(deltaJson, plainText));

  static quill.Document _document(String? deltaJson, String plainText) {
    quill.Document doc;
    try {
      doc = deltaJson != null && deltaJson.isNotEmpty
          ? quill.Document.fromJson(jsonDecode(deltaJson) as List)
          : (quill.Document()..insert(0, plainText));
    } catch (_) {
      doc = quill.Document()..insert(0, plainText);
    }
    return doc;
  }

  String get plainText =>
      quillController.document.toPlainText().replaceAll(softBreak, '\n').trim();

  /// Null, ha a jegyzet üres.
  String? get deltaJson => plainText.isEmpty
      ? null
      : jsonEncode(quillController.document.toDelta().toJson());

  /// A tartalom cseréje (pl. ütközés után a másik változatra).
  void replace({String? deltaJson, String plainText = ''}) {
    quillController.document = _document(deltaJson, plainText);
  }

  /// A tartalom törlése (pl. elküldött megjegyzés után).
  void clear() => quillController.clear();

  void dispose() => quillController.dispose();
}

class NotesEditor extends StatefulWidget {
  const NotesEditor({
    super.key,
    required this.controller,
    this.placeholder,
    this.minLines = 3,
    this.toolbarKey = const Key('taskNotesToolbar'),
    this.editorKey,
    this.focusNode,
    this.footer,
  });

  static const padding = 16.0;

  /// Ennyi sorig nő a doboz, utána görgethető.
  static const maxLines = 8;

  final NotesController controller;

  /// Helykitöltő szöveg (alapból a feladat jegyzetéé).
  final String? placeholder;

  /// Ennyi sor magas üresen.
  final int minLines;

  final Key toolbarKey;
  final Key? editorKey;

  /// Külső fókusz (pl. a megjegyzésküldés után vissza kell adni).
  final FocusNode? focusNode;

  /// A szerkesztő alatt, a dobozon belül (pl. küldés gomb).
  final Widget? footer;

  @override
  State<NotesEditor> createState() => _NotesEditorState();
}

class _NotesEditorState extends State<NotesEditor> {
  FocusNode? _ownFocus;
  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());
  final _scroll = ScrollController();

  @override
  void dispose() {
    _ownFocus?.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final controller = widget.controller.quillController;
    final fontSize = RichTextEditor.bodyStyle(theme).fontSize ?? 14;
    final line = RichTextEditor.lineHeight * fontSize;
    return Container(
      decoration: BoxDecoration(
        color: richFieldFill(theme),
        borderRadius: BorderRadius.circular(AppTheme.controlRadius),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Ugyanaz az eszköztár, mint a jegyzeteknél.
          RichTextToolbar(
            key: widget.toolbarKey,
            controller: controller,
            focusNode: _focus,
            padding: const EdgeInsets.symmetric(horizontal: 6),
          ),
          Divider(height: 1, color: scheme.outlineVariant),
          // Legfeljebb 8 sor magas, utána görgethető.
          ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: widget.minLines * line + 2 * NotesEditor.padding,
              maxHeight:
                  NotesEditor.maxLines * (line + 8) + 2 * NotesEditor.padding,
            ),
            child: RichTextEditor(
              editorKey: widget.editorKey,
              controller: controller,
              focusNode: _focus,
              scrollController: _scroll,
              placeholder: widget.placeholder ?? context.l10n.taskNotesHint,
              padding: const EdgeInsets.all(NotesEditor.padding),
            ),
          ),
          ?widget.footer,
        ],
      ),
    );
  }
}
