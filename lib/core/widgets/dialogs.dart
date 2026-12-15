import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../theme/app_theme.dart';
import 'breakpoints.dart';

/// Megerősítő párbeszédablak. Igazzal tér vissza, ha jóváhagyták.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String? confirmLabel,
  String? cancelLabel,
  bool destructive = true,
}) async {
  // Telefonon alulról felúszó lap, széles képernyőn párbeszédablak.
  final result = await showAdaptiveForm<bool>(
    context,
    builder: (context) => AdaptiveForm(
      title: Text(title),
      content: Text(message),
      actions: [
        // Ugyanolyan magas, mint a jóváhagyó gomb.
        OutlinedButton(
          style: TextButton.styleFrom(
            minimumSize: const Size(64, AppTheme.buttonHeight),
          ),
          onPressed: () => Navigator.pop(context, false),
          child: Text(cancelLabel ?? context.l10n.commonCancel),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.error,
                  foregroundColor: Theme.of(context).colorScheme.onError,
                )
              : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirmLabel ?? context.l10n.commonDelete),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Tájékoztató üzenet egyetlen „Rendben” gombbal.
Future<void> showMessageDialog(
  BuildContext context, {
  required String title,
  required String message,
}) => showAdaptiveForm<void>(
  context,
  builder: (context) => AdaptiveForm(
    title: Text(title),
    content: Text(message),
    actions: [
      FilledButton(
        key: const Key('messageDialogOk'),
        onPressed: () => Navigator.pop(context),
        child: Text(context.l10n.commonOk),
      ),
    ],
  ),
);

/// Egysoros szövegbekérő (pl. lista neve).
Future<String?> showTextInputDialog(
  BuildContext context, {
  required String title,
  String initialValue = '',
  String hint = '',
  String? confirmLabel,

  /// E-mail cím bekérése: e-mail billentyűzet, formátum-ellenőrzés, és a
  /// szokásos (projekt szerkesztő) szélesség.
  bool email = false,
}) => showAdaptiveForm<String>(
  context,
  builder: (_) => _TextInputDialog(
    title: title,
    initialValue: initialValue,
    hint: hint,
    confirmLabel: confirmLabel,
    email: email,
  ),
);

final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// A vezérlőt a widget állapota birtokolja, így csak akkor szabadul fel,
/// amikor a párbeszédablak (a bezáró animáció után) ténylegesen eltűnik.
class _TextInputDialog extends StatefulWidget {
  const _TextInputDialog({
    required this.title,
    required this.initialValue,
    required this.hint,
    required this.confirmLabel,
    this.email = false,
  });

  final String title;
  final String initialValue;
  final String hint;
  final String? confirmLabel;
  final bool email;

  @override
  State<_TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<_TextInputDialog> {
  late final _controller = TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _error;

  void _submit() {
    final v = _controller.text.trim();
    if (v.isEmpty) return;
    if (widget.email && !_emailPattern.hasMatch(v)) {
      setState(() => _error = context.l10n.valEmailInvalid);
      return;
    }
    Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) => AdaptiveForm(
    title: Text(widget.title),
    // Szélesebb, mint pl. az új projekt ablaka (hosszabb címekhez).
    content: widget.email
        ? TextField(
            key: const Key('textInputEmail'),
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(
              hintText: widget.hint,
              prefixIcon: const Icon(Icons.mail_outline),
              errorText: _error,
            ),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _submit(),
          )
        : SizedBox(
            width: 512,
            child: TextField(
              controller: _controller,
              autofocus: true,
              decoration: InputDecoration(hintText: widget.hint),
              textCapitalization: TextCapitalization.sentences,
              onSubmitted: (_) => _submit(),
            ),
          ),
    actions: [
      OutlinedButton(
        style: TextButton.styleFrom(
          minimumSize: const Size(64, AppTheme.buttonHeight),
        ),
        onPressed: () => Navigator.pop(context),
        child: Text(context.l10n.commonCancel),
      ),
      FilledButton(
        key: const Key('textInputConfirm'),
        onPressed: _submit,
        child: Text(widget.confirmLabel ?? context.l10n.commonSave),
      ),
    ],
  );
}

/// Űrlap megnyitása: széles képernyőn párbeszédablak, telefonon alulról
/// felúszó lap. A [builder] egy [AdaptiveForm]-ot adjon vissza.
Future<T?> showAdaptiveForm<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  if (Breakpoints.isWide(context)) {
    return showDialog<T>(context: context, builder: builder);
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: builder,
  );
}

/// Űrlap tartalma: széles képernyőn [AlertDialog], telefonon (alsó lapon)
/// cím, tartalom és alul a gombok.
class AdaptiveForm extends StatelessWidget {
  const AdaptiveForm({
    super.key,
    required this.title,
    required this.content,
    required this.actions,
  });

  final Widget title;
  final Widget content;
  final List<Widget> actions;

  /// A párbeszédablakok szabványos tartalomszélessége széles képernyőn
  /// (a projekt szerkesztéséé).
  static const double standardWidth = 420;

  /// A gombok: a szöveges gomb (pl. Mégse) ugyanolyan magas, mint a
  /// jóváhagyó (kitöltött) gomb.
  List<Widget> _actions(BuildContext context) {
    final base = TextButtonTheme.of(context).style ?? const ButtonStyle();
    final data = TextButtonThemeData(
      style: base.copyWith(
        minimumSize: const WidgetStatePropertyAll(
          Size(64, AppTheme.buttonHeight),
        ),
      ),
    );
    return [for (final a in actions) TextButtonTheme(data: data, child: a)];
  }

  @override
  Widget build(BuildContext context) {
    final actions = _actions(context);
    if (Breakpoints.isWide(context)) {
      // Legfeljebb olyan széles, mint a feladat adatlapja.
      return AlertDialog(
        constraints: const BoxConstraints(maxWidth: 560),
        title: title,
        // Alapból legalább olyan széles, mint a projekt szerkesztése (ez a
        // szabványos szélesség); a szélesebb tartalom megtarthatja a sajátját.
        content: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: standardWidth),
          child: content,
        ),
        actions: actions,
      );
    }
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DefaultTextStyle(
                style: theme.textTheme.titleLarge!,
                child: title,
              ),
              const SizedBox(height: 16),
              Flexible(child: content),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                spacing: 8,
                children: actions,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Telefonon alsó lap, széles képernyőn párbeszédablak.
Future<T?> showAdaptiveSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  if (Breakpoints.isWide(context)) {
    return showDialog<T>(
      context: context,
      builder: (context) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 760),
          child: builder(context),
        ),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: builder,
  );
}

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 10),
        persist: false,
        content: Text(message),
      ),
    );
}
