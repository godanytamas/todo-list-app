import 'dart:convert';

import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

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

  static quill.QuillController _create(String? deltaJson, String plainText) {
    quill.Document doc;
    try {
      doc = deltaJson != null && deltaJson.isNotEmpty
          ? quill.Document.fromJson(jsonDecode(deltaJson) as List)
          : (quill.Document()..insert(0, plainText));
    } catch (_) {
      doc = quill.Document()..insert(0, plainText);
    }
    return quill.QuillController(
      document: doc,
      selection: const TextSelection.collapsed(offset: 0),
    );
  }

  String get plainText => quillController.document.toPlainText().trim();

  /// Null, ha a jegyzet üres.
  String? get deltaJson => plainText.isEmpty
      ? null
      : jsonEncode(quillController.document.toDelta().toJson());

  void dispose() => quillController.dispose();
}

/// Linkek megnyitása az alapértelmezett böngészőben.
Future<void> openExternalLink(String url) async {
  final uri = Uri.tryParse(url.contains('://') ? url : 'https://$url');
  if (uri != null) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

class NotesEditor extends StatefulWidget {
  const NotesEditor({super.key, required this.controller});

  final NotesController controller;

  @override
  State<NotesEditor> createState() => _NotesEditorState();
}

class _NotesEditorState extends State<NotesEditor> {
  final _focus = FocusNode();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // A helyőrző ugyanolyan, mint a többi mező hint szövege.
    final hintStyle = (theme.textTheme.bodyLarge ?? const TextStyle())
        .copyWith(color: scheme.onSurfaceVariant)
        .merge(theme.inputDecorationTheme.hintStyle);
    final controller = widget.controller.quillController;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          quill.QuillSimpleToolbar(
            controller: controller,
            config: const quill.QuillSimpleToolbarConfig(
              multiRowsDisplay: true,
              toolbarIconAlignment: WrapAlignment.start,
              showDividers: false,
              showFontFamily: false,
              showFontSize: false,
              showSmallButton: false,
              showStrikeThrough: false,
              showColorButton: false,
              showBackgroundColorButton: false,
              showClearFormat: false,
              showAlignmentButtons: false,
              showListCheck: false,
              showQuote: false,
              showIndent: false,
              showUndo: false,
              showRedo: false,
              showSearchButton: false,
              showSubscript: false,
              showSuperscript: false,
              showInlineCode: true,
              showCodeBlock: true,
              showHeaderStyle: true,
              buttonOptions: quill.QuillSimpleToolbarButtonOptions(
                selectHeaderStyleDropdownButton:
                    quill.QuillToolbarSelectHeaderStyleDropdownButtonOptions(
                      attributes: [
                        quill.Attribute.header,
                        quill.Attribute.h1,
                        quill.Attribute.h2,
                        quill.Attribute.h3,
                        quill.Attribute.h4,
                        quill.Attribute.h5,
                        quill.Attribute.h6,
                      ],
                    ),
              ),
            ),
          ),
          Divider(height: 1, color: scheme.outlineVariant),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 96, maxHeight: 280),
            child: quill.QuillEditor(
              controller: controller,
              focusNode: _focus,
              scrollController: _scroll,
              config: quill.QuillEditorConfig(
                placeholder: context.l10n.taskNotesHint,
                customStyles: quill.DefaultStyles(
                  placeHolder: quill.DefaultTextBlockStyle(
                    hintStyle,
                    quill.HorizontalSpacing.zero,
                    quill.VerticalSpacing.zero,
                    quill.VerticalSpacing.zero,
                    null,
                  ),
                ),
                padding: const EdgeInsets.all(14),
                onLaunchUrl: openExternalLink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
