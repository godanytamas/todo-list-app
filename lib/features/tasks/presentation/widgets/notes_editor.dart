import 'dart:convert';

import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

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

  static const lineHeight = 1.5;
  static const padding = 16.0;

  /// Ennyi sorig nő a doboz, utána görgethető.
  static const maxLines = 8;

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
    final body = (theme.textTheme.bodyLarge ?? const TextStyle()).copyWith(
      color: scheme.onSurface,
      height: NotesEditor.lineHeight,
    );
    const lineGap = quill.VerticalSpacing(4, 4);
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(AppTheme.controlRadius),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          quill.QuillSimpleToolbar(
            controller: controller,
            config: quill.QuillSimpleToolbarConfig(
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
              // A kód mindig teljes blokk (soron belüli kód nincs).
              showInlineCode: false,
              showCodeBlock: true,
              showHeaderStyle: true,
              buttonOptions: quill.QuillSimpleToolbarButtonOptions(
                // Gombnyomás után a fókusz visszakerül a szerkesztőbe, így a
                // bekapcsolt formázás a következő leütésre is érvényes.
                base: quill.QuillToolbarBaseButtonOptions(
                  afterButtonPressed: _focus.requestFocus,
                ),
                selectHeaderStyleDropdownButton:
                    quill.QuillToolbarSelectHeaderStyleDropdownButtonOptions(
                      attributes: const [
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
          // Legfeljebb 8 sor magas, utána görgethető.
          ConstrainedBox(
            constraints: BoxConstraints(
              minHeight:
                  3 * NotesEditor.lineHeight * (body.fontSize ?? 16) +
                  2 * NotesEditor.padding,
              maxHeight:
                  NotesEditor.maxLines *
                      (NotesEditor.lineHeight * (body.fontSize ?? 16) + 8) +
                  2 * NotesEditor.padding,
            ),
            child: quill.QuillEditor(
              controller: controller,
              focusNode: _focus,
              scrollController: _scroll,
              config: quill.QuillEditorConfig(
                placeholder: context.l10n.taskNotesHint,
                customStyles: quill.DefaultStyles(
                  placeHolder: quill.DefaultTextBlockStyle(
                    hintStyle.copyWith(height: NotesEditor.lineHeight),
                    quill.HorizontalSpacing.zero,
                    lineGap,
                    quill.VerticalSpacing.zero,
                    null,
                  ),
                  // Szellősebb bekezdések.
                  paragraph: quill.DefaultTextBlockStyle(
                    body,
                    quill.HorizontalSpacing.zero,
                    lineGap,
                    quill.VerticalSpacing.zero,
                    null,
                  ),
                  code: quill.DefaultTextBlockStyle(
                    body.copyWith(
                      fontFamily: 'monospace',
                      fontFamilyFallback: const ['Menlo', 'Courier New'],
                      fontSize: (body.fontSize ?? 16) - 2,
                      height: 1.45,
                    ),
                    const quill.HorizontalSpacing(0, 0),
                    const quill.VerticalSpacing(8, 8),
                    quill.VerticalSpacing.zero,
                    BoxDecoration(
                      color: scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                  ),
                ),
                padding: const EdgeInsets.all(NotesEditor.padding),
                onLaunchUrl: openExternalLink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
