import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_font_sizes.dart';

/// Sortörés ugyanazon a ponton belül (Shift+Enter): listában nem nyit új
/// pontot, a szöveg a következő sorban folytatódik.
const softBreak = ' ';

/// Linkek megnyitása az alapértelmezett böngészőben.
Future<void> openExternalLink(String url) async {
  final uri = Uri.tryParse(url.contains('://') ? url : 'https://$url');
  if (uri != null) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

/// Szöveges szerkesztő vezérlő, amelybe a beillesztett szöveg a forrás
/// formázása nélkül, sima bekezdés szövegként kerül (lásd
/// [insertPlainText]).
quill.QuillController plainPasteController({
  required quill.Document document,
  TextSelection selection = const TextSelection.collapsed(offset: 0),
}) {
  late final quill.QuillController controller;
  controller = quill.QuillController(
    document: document,
    selection: selection,
    // A beillesztés felülírása csak ezen a (kísérleti) ponton lehetséges.
    // ignore: experimental_member_use
    config: quill.QuillControllerConfig(
      // ignore: experimental_member_use
      clipboardConfig: quill.QuillClipboardConfig(
        // ignore: experimental_member_use
        onClipboardPaste: () => _pastePlain(controller),
      ),
    ),
  );
  return controller;
}

Future<bool> _pastePlain(quill.QuillController controller) async {
  final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
  if (controller.readOnly || !controller.selection.isValid) return true;
  if (text != null && text.isNotEmpty) insertPlainText(controller, text);
  return true;
}

/// A [text] beillesztése a kijelölés helyére formázás nélkül: se a forrás
/// stílusa (betűtípus, méret, szín, félkövér…), se a kurzor előtti szöveg
/// stílusa nem öröklődik; a szöveg a bekezdés („p”) stílusát kapja. A
/// sor jellege (például ha listaelembe illesztünk) marad, és a felismert
/// linkek kattinthatók maradnak.
void insertPlainText(quill.QuillController controller, String text) {
  final clean = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  if (clean.isEmpty) return;
  final sel = controller.selection;
  final start = sel.start;
  controller
    ..toggledStyle = const quill.Style()
    ..replaceText(
      start,
      sel.end - start,
      clean,
      TextSelection.collapsed(offset: start + clean.length),
    );
  final end = math.min(start + clean.length, controller.document.length - 1);
  final keys = <String>{
    for (final op in controller.document.toDelta().slice(start, end).toList())
      ...?op.attributes?.keys.where(
        (k) =>
            quill.Attribute.inlineKeys.contains(k) &&
            k != quill.Attribute.link.key,
      ),
  };
  for (final key in keys) {
    controller.formatText(
      start,
      end - start,
      quill.Attribute.fromKeyValue(key, null),
    );
  }
  controller.updateSelection(
    TextSelection.collapsed(offset: end),
    quill.ChangeSource.local,
  );
}

/// A mezők háttérszíne: az eszköztár és a kódblokk is ezt használja.
Color richFieldFill(ThemeData theme) =>
    theme.inputDecorationTheme.fillColor ?? theme.colorScheme.surfaceContainer;

/// Asztali gépen és weben az eszköztár nyilakkal is görgethető.
bool get _arrowsSupported =>
    kIsWeb ||
    switch (defaultTargetPlatform) {
      TargetPlatform.macOS ||
      TargetPlatform.windows ||
      TargetPlatform.linux => true,
      _ => false,
    };

/// A jegyzetek és a feladatok közös formázó eszköztára: vékony ikonok, egy
/// balra igazított, vízszintesen görgethető sor. Asztali gépen és weben a
/// két szélén nyilak is görgetik, ha nem fér ki.
class RichTextToolbar extends StatefulWidget {
  const RichTextToolbar({
    super.key,
    required this.controller,
    required this.focusNode,
    this.padding = EdgeInsets.zero,
  });

  final quill.QuillController controller;

  /// Gombnyomás után ide kerül vissza a fókusz, így a bekapcsolt formázás a
  /// következő leütésre is érvényes.
  final FocusNode focusNode;
  final EdgeInsetsGeometry padding;

  @override
  State<RichTextToolbar> createState() => _RichTextToolbarState();
}

class _RichTextToolbarState extends State<RichTextToolbar> {
  final _scroll = ScrollController();
  bool _canBack = false;
  bool _canForward = false;

  static const _height = 44.0;
  static const _step = 240.0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_update);
    WidgetsBinding.instance.addPostFrameCallback((_) => _update());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _update() {
    if (!mounted || !_scroll.hasClients) return;
    final p = _scroll.position;
    final back = p.pixels > p.minScrollExtent + 0.5;
    final forward = p.pixels < p.maxScrollExtent - 0.5;
    if (back != _canBack || forward != _canForward) {
      setState(() {
        _canBack = back;
        _canForward = forward;
      });
    }
  }

  void _by(double delta) {
    final p = _scroll.position;
    unawaited(
      _scroll.animateTo(
        (p.pixels + delta).clamp(p.minScrollExtent, p.maxScrollExtent),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final toolbar = quill.QuillSimpleToolbar(
      controller: widget.controller,
      config: quill.QuillSimpleToolbarConfig(
        // Wrap, de egy görgethető sorban: így a gombok balra igazodnak.
        multiRowsDisplay: true,
        toolbarIconAlignment: WrapAlignment.start,
        showDividers: true,
        sectionDividerColor: scheme.outlineVariant,
        color: Colors.transparent,
        // Ezek felugró ablakot nyitnának (telefonon csak alsó lap lehet).
        showFontFamily: false,
        showFontSize: false,
        showColorButton: false,
        showBackgroundColorButton: false,
        showSearchButton: false,
        showSubscript: false,
        showSuperscript: false,
        showSmallButton: false,
        showInlineCode: true,
        showAlignmentButtons: true,
        showJustifyAlignment: false,
        headerStyleType: quill.HeaderStyleType.buttons,
        buttonOptions: _buttonOptions(scheme),
      ),
    );

    // A nyíl csak akkor látszik, ha arra van még mit görgetni.
    Widget arrow(IconData icon, bool visible, double delta, String key) =>
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 150),
          child: visible
              ? IconButton(
                  key: Key(key),
                  iconSize: 18,
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 34,
                  ),
                  padding: EdgeInsets.zero,
                  icon: Icon(icon),
                  onPressed: () => _by(delta),
                )
              : const SizedBox(width: 0),
        );

    final arrows = _arrowsSupported;
    return SizedBox(
      height: _height,
      child: Row(
        children: [
          if (arrows)
            arrow(
              LucideIcons300.chevronLeft,
              _canBack,
              -_step,
              'richToolbarBack',
            ),
          Expanded(
            child: NotificationListener<ScrollMetricsNotification>(
              onNotification: (_) {
                WidgetsBinding.instance.addPostFrameCallback((_) => _update());
                return false;
              },
              child: SingleChildScrollView(
                key: const Key('richToolbarScroll'),
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                padding: widget.padding,
                child: Align(alignment: Alignment.centerLeft, child: toolbar),
              ),
            ),
          ),
          if (arrows)
            arrow(
              LucideIcons300.chevronRight,
              _canForward,
              _step,
              'richToolbarForward',
            ),
        ],
      ),
    );
  }

  /// A címsor gombok sorrendje (a Quill alapértelmezése).
  static const _headerAttributes = [
    quill.Attribute.header,
    quill.Attribute.h1,
    quill.Attribute.h2,
    quill.Attribute.h3,
  ];

  quill.QuillSimpleToolbarButtonOptions _buttonOptions(ColorScheme scheme) {
    const iconSize = 18.0;
    final iconTheme = quill.QuillIconTheme(
      iconButtonUnselectedData: const quill.IconButtonData(
        constraints: BoxConstraints(minWidth: 34, minHeight: 34),
        padding: EdgeInsets.all(6),
      ),
      // A kijelölt gomb (pl. P, H1) felirata is a kitöltött háttérhez
      // illő színű, mint a kijelölt ikonoké.
      iconButtonSelectedData: quill.IconButtonData(
        constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
        padding: const EdgeInsets.all(6),
        color: scheme.onPrimary,
      ),
    );
    // A Quill a normál szöveget „N”-nel jelöli; nálunk „P” (paragraph).
    // A gombok mindig ebben a sorrendben épülnek, így a sorszámból tudjuk,
    // melyik címsorhoz tartozik az adott gomb.
    var headerIndex = 0;
    // A Quill dinamikus típusú paraméterekkel hívja (a pontos típus
    // futásidőben hibát okozna).
    Widget headerButton(dynamic options, dynamic extraOptions) {
      final extra =
          extraOptions
              as quill.QuillToolbarSelectHeaderStyleButtonsExtraOptions;
      final attribute =
          _headerAttributes[headerIndex++ % _headerAttributes.length];
      final current =
          extra.controller
              .getSelectionStyle()
              .attributes[quill.Attribute.header.key] ??
          quill.Attribute.header;
      final selected = current == attribute;
      final label = attribute == quill.Attribute.header
          ? 'P'
          : 'H${attribute.value}';
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: kIsWeb ? 5 : 1),
        child: quill.QuillToolbarIconButton(
          key: Key('richHeader-$label'),
          iconTheme: iconTheme,
          isSelected: selected,
          onPressed: () {
            extra.controller.formatSelection(
              selected ? quill.Attribute.header : attribute,
            );
            widget.focusNode.requestFocus();
          },
          icon: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: iconSize * 0.7,
              color: selected
                  ? iconTheme.iconButtonSelectedData?.color
                  : iconTheme.iconButtonUnselectedData?.color,
            ),
          ),
        ),
      );
    }

    return quill.QuillSimpleToolbarButtonOptions(
      base: quill.QuillToolbarBaseButtonOptions(
        iconSize: iconSize,
        // Az ikon akkora, mint a P/H1/H2 gombok felirata.
        iconButtonFactor: 1,
        iconTheme: iconTheme,
        afterButtonPressed: widget.focusNode.requestFocus,
      ),
      selectHeaderStyleButtons:
          quill.QuillToolbarSelectHeaderStyleButtonsOptions(
            childBuilder: headerButton,
          ),
      undoHistory: const quill.QuillToolbarHistoryButtonOptions(
        iconData: LucideIcons300.undo2,
      ),
      redoHistory: const quill.QuillToolbarHistoryButtonOptions(
        iconData: LucideIcons300.redo2,
      ),
      bold: const quill.QuillToolbarToggleStyleButtonOptions(
        iconData: LucideIcons300.bold,
      ),
      italic: const quill.QuillToolbarToggleStyleButtonOptions(
        iconData: LucideIcons300.italic,
      ),
      underLine: const quill.QuillToolbarToggleStyleButtonOptions(
        iconData: LucideIcons300.underline,
      ),
      strikeThrough: const quill.QuillToolbarToggleStyleButtonOptions(
        iconData: LucideIcons300.strikethrough,
      ),
      inlineCode: const quill.QuillToolbarToggleStyleButtonOptions(
        iconData: LucideIcons300.code,
      ),
      clearFormat: const quill.QuillToolbarClearFormatButtonOptions(
        iconData: LucideIcons300.removeFormatting,
      ),
      listNumbers: const quill.QuillToolbarToggleStyleButtonOptions(
        iconData: LucideIcons300.listOrdered,
      ),
      listBullets: const quill.QuillToolbarToggleStyleButtonOptions(
        iconData: LucideIcons300.list,
      ),
      toggleCheckList: const quill.QuillToolbarToggleCheckListButtonOptions(
        iconData: LucideIcons300.listChecks,
      ),
      codeBlock: const quill.QuillToolbarToggleStyleButtonOptions(
        iconData: LucideIcons300.squareCode,
      ),
      quote: const quill.QuillToolbarToggleStyleButtonOptions(
        iconData: LucideIcons300.textQuote,
      ),
      indentIncrease: const quill.QuillToolbarIndentButtonOptions(
        iconData: LucideIcons300.listIndentIncrease,
      ),
      indentDecrease: const quill.QuillToolbarIndentButtonOptions(
        iconData: LucideIcons300.listIndentDecrease,
      ),
      linkStyle: const quill.QuillToolbarLinkStyleButtonOptions(
        iconData: LucideIcons300.link,
      ),
      selectAlignmentButtons:
          const quill.QuillToolbarSelectAlignmentButtonOptions(
            iconsData: quill.QuillSelectAlignmentValues(
              leftAlignment: LucideIcons300.textAlignStart,
              centerAlignment: LucideIcons300.textAlignCenter,
              rightAlignment: LucideIcons300.textAlignEnd,
              justifyAlignment: LucideIcons300.textAlignJustify,
            ),
          ),
    );
  }
}

class _SoftBreakIntent extends Intent {
  const _SoftBreakIntent();
}

/// A jegyzetek és a feladatok közös szerkesztője: a menüvel azonos méretű,
/// vékonyabb betű, első sorhoz igazított jelölők, Shift+Enter sortörés, a
/// mezők színével kitöltött kódblokk.
class RichTextEditor extends StatelessWidget {
  const RichTextEditor({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.scrollController,
    required this.placeholder,
    this.padding = EdgeInsets.zero,
    this.expands = false,
    this.scrollable = true,
    this.editorKey,
    this.editorStateKey,
  });

  /// A belső QuillEditor kulcsa (a tesztek ezzel találják meg).
  final Key? editorKey;

  /// A szerkesztő belső állapotának kulcsa (a közös szerkesztésben a
  /// többiek kurzorának elhelyezéséhez).
  final GlobalKey<quill.EditorState>? editorStateKey;

  final quill.QuillController controller;
  final FocusNode focusNode;
  final ScrollController scrollController;
  final String placeholder;
  final EdgeInsetsGeometry padding;
  final bool expands;

  /// Hamis: a tartalom teljes magasságban jelenik meg (pl. csak olvasható
  /// megjegyzés egy görgethető lapon).
  final bool scrollable;

  /// Sormagasság a betűméret arányában.
  static const lineHeight = 1.5;

  /// A szerkesztő betűstílusa (az oldalsó menüvel azonos méret, 14).
  static TextStyle bodyStyle(ThemeData theme) =>
      (theme.textTheme.bodyMedium ?? const TextStyle()).copyWith(
        color: theme.colorScheme.onSurface,
        fontSize: AppFontSizes.richTextBody,
        // Normál szövegnél vékonyabb betű, mint az app többi részén.
        fontWeight: FontWeight.w400,
        height: lineHeight,
      );

  void _insertSoftBreak() {
    final sel = controller.selection;
    if (!sel.isValid) return;
    controller.replaceText(
      sel.start,
      sel.end - sel.start,
      softBreak,
      TextSelection.collapsed(offset: sel.start + 1),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fieldFill = richFieldFill(theme);
    final body = bodyStyle(theme);
    final fontSize = body.fontSize ?? 14;
    final firstLine = fontSize * lineHeight;
    final hint = body.copyWith(color: scheme.onSurfaceVariant);
    final mono = body.copyWith(
      fontFamily: 'monospace',
      fontFamilyFallback: const ['Menlo', 'Courier New', 'Courier'],
      fontSize: fontSize - 1,
      height: 1.45,
    );
    return Shortcuts(
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.enter, shift: true):
            _SoftBreakIntent(),
        SingleActivator(LogicalKeyboardKey.numpadEnter, shift: true):
            _SoftBreakIntent(),
      },
      child: Actions(
        actions: {
          _SoftBreakIntent: CallbackAction<_SoftBreakIntent>(
            onInvoke: (_) {
              _insertSoftBreak();
              return null;
            },
          ),
        },
        child: quill.QuillEditor(
          key: editorKey,
          controller: controller,
          focusNode: focusNode,
          scrollController: scrollController,
          config: quill.QuillEditorConfig(
            editorKey: editorStateKey,
            placeholder: placeholder,
            expands: expands,
            scrollable: scrollable,
            showCursor: !controller.readOnly,
            padding: padding,
            onLaunchUrl: openExternalLink,
            // A jelölőnégyzet az első sorhoz igazodik, nem a több soros pont
            // közepéhez.
            // ignore: experimental_member_use
            customLeadingBlockBuilder: (node, config) {
              final a = config.attribute;
              if (a != quill.Attribute.checked &&
                  a != quill.Attribute.unchecked) {
                return null;
              }
              return Align(
                alignment: AlignmentDirectional.topEnd,
                child: SizedBox(
                  height: firstLine,
                  child: quill.QuillCheckboxPoint(
                    size: config.lineSize ?? fontSize,
                    value: config.value,
                    enabled: config.enabled ?? true,
                    onChanged: config.onCheckboxTap,
                    uiBuilder: config.uiBuilder,
                  ),
                ),
              );
            },
            customStyles: quill.DefaultStyles(
              placeHolder: quill.DefaultTextBlockStyle(
                hint,
                quill.HorizontalSpacing.zero,
                const quill.VerticalSpacing(4, 4),
                quill.VerticalSpacing.zero,
                null,
              ),
              paragraph: quill.DefaultTextBlockStyle(
                body,
                quill.HorizontalSpacing.zero,
                const quill.VerticalSpacing(4, 4),
                quill.VerticalSpacing.zero,
                null,
              ),
              // A felsorolás jele és száma a szöveg első sorával egy
              // magasságban. A kipipált és a nem kipipált elem külön
              // blokkba kerül, ezért a blokkok közti térköz (2 + 2) egyezik
              // a blokkon belüli sorközzel (2 + 2): pipáláskor nem ugrik a
              // sor.
              lists: quill.DefaultListBlockStyle(
                body,
                quill.HorizontalSpacing.zero,
                const quill.VerticalSpacing(2, 2),
                const quill.VerticalSpacing(2, 2),
                null,
                null,
              ),
              leading: quill.DefaultTextBlockStyle(
                body,
                quill.HorizontalSpacing.zero,
                quill.VerticalSpacing.zero,
                quill.VerticalSpacing.zero,
                null,
              ),
              code: quill.DefaultTextBlockStyle(
                mono,
                quill.HorizontalSpacing.zero,
                const quill.VerticalSpacing(8, 8),
                quill.VerticalSpacing.zero,
                BoxDecoration(
                  color: fieldFill,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              inlineCode: quill.InlineCodeStyle(
                style: mono,
                backgroundColor: fieldFill,
                radius: const Radius.circular(4),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
