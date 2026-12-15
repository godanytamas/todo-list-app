import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/dialogs.dart';
import '../application/user_profile.dart';

/// Vezetéknév és keresztnév mező, a nyelv szokásos sorrendjében
/// (magyarul a vezetéknév elöl).
class NameFields extends StatelessWidget {
  const NameFields({
    super.key,
    required this.firstName,
    required this.lastName,
    this.autofocus = false,
    this.onSubmitted,
  });

  final TextEditingController firstName;
  final TextEditingController lastName;
  final bool autofocus;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final huOrder = Localizations.localeOf(context).languageCode == 'hu';
    Widget field({
      required Key key,
      required TextEditingController controller,
      required String label,
      required String autofill,
      required bool first,
    }) => TextFormField(
      key: key,
      controller: controller,
      autofocus: autofocus && first,
      textCapitalization: TextCapitalization.words,
      autofillHints: [autofill],
      textInputAction: first ? TextInputAction.next : TextInputAction.done,
      onFieldSubmitted: first ? null : (_) => onSubmitted?.call(),
      validator: (s) => (s ?? '').trim().isEmpty ? l10n.valNameRequired : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.person_outline),
      ),
    );

    final last = field(
      key: const Key('lastNameField'),
      controller: lastName,
      label: l10n.authLastName,
      autofill: AutofillHints.familyName,
      first: huOrder,
    );
    final given = field(
      key: const Key('firstNameField'),
      controller: firstName,
      label: l10n.authFirstName,
      autofill: AutofillHints.givenName,
      first: !huOrder,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: huOrder
          ? [last, const SizedBox(height: 12), given]
          : [given, const SizedBox(height: 12), last],
    );
  }
}

/// A név módosítása párbeszédablakban; a megadott nevet adja vissza.
Future<UserProfile?> showNameDialog(
  BuildContext context, {
  required UserProfile initial,
}) => showAdaptiveForm<UserProfile>(
  context,
  builder: (_) => _NameDialog(initial: initial),
);

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.initial});

  final UserProfile initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  final _form = GlobalKey<FormState>();
  late final _first = TextEditingController(text: widget.initial.firstName);
  late final _last = TextEditingController(text: widget.initial.lastName);

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(
      context,
      UserProfile(firstName: _first.text.trim(), lastName: _last.text.trim()),
    );
  }

  @override
  Widget build(BuildContext context) => AdaptiveForm(
    title: Text(context.l10n.profileChangeName),
    // Ugyanolyan felépítés, mint az email-cím módosításánál.
    content: SizedBox(
      width: 400,
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          child: NameFields(
            firstName: _first,
            lastName: _last,
            autofocus: true,
            onSubmitted: _submit,
          ),
        ),
      ),
    ),
    actions: [
      OutlinedButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.l10n.commonCancel),
      ),
      FilledButton(onPressed: _submit, child: Text(context.l10n.commonSave)),
    ],
  );
}
