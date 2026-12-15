import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../subscription/application/subscription_providers.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/widgets/dialogs.dart';
import '../../application/note_lock_actions.dart';
import '../../application/note_lock_providers.dart';
import '../../domain/project_note.dart';

const _minLength = 4;

/// A zárolt jegyzet helyén: jelszó mező, Face ID / Touch ID, feloldás,
/// elfelejtett jelszó.
class LockedNoteView extends ConsumerStatefulWidget {
  const LockedNoteView({super.key, required this.note});

  final ProjectNote note;

  @override
  ConsumerState<LockedNoteView> createState() => _LockedNoteViewState();
}

class _LockedNoteViewState extends ConsumerState<LockedNoteView> {
  final _password = TextEditingController();
  bool _biometric = false;
  bool _sync = false;
  bool _canBiometric = false;
  bool _canSync = false;
  bool _hasDeviceKey = false;
  bool _wrong = false;
  bool _busy = false;

  NoteLockActions get _actions => ref.read(noteLockActionsProvider);

  @override
  void initState() {
    super.initState();
    unawaited(_loadDeviceState());
  }

  Future<void> _loadDeviceState() async {
    final can = await ref.read(biometricGateProvider).available();
    final hasKey = await _actions.hasDeviceKey(widget.note);
    final synced = await _actions.isKeySynced(widget.note);
    // Kulcsszinkron (iCloud-kulcskarika) csak fizetős csomagban: free-ben a
    // zár csak ezen az eszközön emlékszik.
    final canSync =
        ref.read(noteKeyStoreProvider).canSync &&
        ref.read(myLimitsProvider).noteKeySync;
    if (!mounted) return;
    setState(() {
      _canBiometric = can;
      _canSync = can && canSync;
      _hasDeviceKey = hasKey;
      _biometric = hasKey;
      _sync = synced;
    });
  }

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _unlock() async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await _actions.unlockWithPassword(
      widget.note,
      _password.text,
      biometric: _biometric,
      sync: _sync,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _wrong = !ok;
    });
  }

  Future<void> _unlockBiometric() async {
    final ok = await _actions.unlockWithBiometrics(
      widget.note,
      context.l10n.noteBiometricReason(widget.note.title),
    );
    if (!ok && mounted) setState(() => _hasDeviceKey = _hasDeviceKey);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Column(
            key: const Key('lockedNote'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                Icons.lock_rounded,
                size: 48,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.noteLocked,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                l10n.noteLockedHint,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              if (_hasDeviceKey) ...[
                FilledButton.icon(
                  key: const Key('noteUnlockBiometric'),
                  icon: const Icon(Icons.fingerprint_rounded),
                  label: Text(l10n.noteUnlockBiometric),
                  onPressed: () => unawaited(_unlockBiometric()),
                ),
                const SizedBox(height: 16),
              ],
              TextField(
                key: const Key('notePassword'),
                controller: _password,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  hintText: l10n.notePassword,
                  prefixIcon: const Icon(Icons.key_rounded),
                  errorText: _wrong ? l10n.noteWrongPassword : null,
                ),
                onChanged: (_) {
                  if (_wrong) setState(() => _wrong = false);
                },
                onSubmitted: (_) => unawaited(_unlock()),
              ),
              if (_canBiometric)
                CheckboxListTile(
                  key: const Key('noteRemember'),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _biometric,
                  title: Text(
                    l10n.noteBiometricOption,
                    style: theme.textTheme.bodyMedium,
                  ),
                  onChanged: (v) => setState(() => _biometric = v ?? false),
                ),
              if (_canSync && _biometric)
                _SyncOption(
                  key: const Key('noteSync'),
                  value: _sync,
                  onChanged: (v) => setState(() => _sync = v),
                ),
              const SizedBox(height: 8),
              (_hasDeviceKey ? OutlinedButton.icon : FilledButton.icon)(
                key: const Key('noteUnlock'),
                icon: _busy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.lock_open_rounded),
                label: Text(l10n.noteUnlock),
                onPressed: _busy ? null : () => unawaited(_unlock()),
              ),
              const SizedBox(height: 4),
              TextButton(
                key: const Key('noteForgot'),
                onPressed: () =>
                    unawaited(forgotNotePassword(context, ref, widget.note)),
                child: Text(l10n.noteForgotPassword),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Jelszó beállítása vagy módosítása (módosítani csak feloldott jegyzeten
/// lehet, ezt a menü biztosítja).
Future<void> setNotePassword(
  BuildContext context,
  WidgetRef ref,
  ProjectNote note,
) async {
  final l10n = context.l10n;
  final device = await _deviceOptions(ref, note);
  if (!context.mounted) return;
  final result = await showAdaptiveForm<_NewPassword>(
    context,
    builder: (_) => _NewPasswordForm(
      title: note.isLocked ? l10n.noteChangePassword : l10n.noteSetPassword,
      device: device,
    ),
  );
  if (result == null) return;
  final actions = ref.read(noteLockActionsProvider);
  var escrowed = true;
  if (note.isLocked) {
    await actions.changePassword(
      note,
      result.password,
      biometric: result.biometric,
      sync: result.sync,
    );
  } else {
    escrowed = await actions.enable(
      note,
      result.password,
      biometric: result.biometric,
      sync: result.sync,
    );
  }
  if (!context.mounted) return;
  showSnack(context, escrowed ? l10n.notePasswordSaved : l10n.noteEscrowFailed);
}

/// Jelszóvédelem kikapcsolása (csak feloldott jegyzeten).
Future<void> removeNotePassword(WidgetRef ref, ProjectNote note) =>
    ref.read(noteLockActionsProvider).disable(note);

/// Elfelejtett jelszó: kód küldése e-mailben, majd a kóddal új jelszó.
Future<void> forgotNotePassword(
  BuildContext context,
  WidgetRef ref,
  ProjectNote note,
) async {
  final l10n = context.l10n;
  final ok = await showConfirmDialog(
    context,
    title: l10n.noteResetTitle,
    message: l10n.noteResetMessage,
    confirmLabel: l10n.noteResetSend,
    destructive: false,
  );
  if (!ok || !context.mounted) return;
  final service = ref.read(noteResetServiceProvider);
  final String email;
  try {
    email = await service.requestCode(note.id);
  } catch (e) {
    if (context.mounted) showSnack(context, _resetError(l10n, e));
    return;
  }
  final device = await _deviceOptions(ref, note);
  if (!context.mounted) return;
  final result = await showAdaptiveForm<_NewPassword>(
    context,
    builder: (_) => _NewPasswordForm(
      title: l10n.noteResetTitle,
      message: l10n.noteResetSent(email),
      askCode: true,
      device: device,
    ),
  );
  if (result == null) return;
  try {
    await ref
        .read(noteLockActionsProvider)
        .resetWithCode(
          note,
          result.code,
          result.password,
          biometric: result.biometric,
          sync: result.sync,
        );
  } catch (e) {
    if (context.mounted) showSnack(context, _resetError(l10n, e));
    return;
  }
  if (context.mounted) showSnack(context, l10n.noteResetDone);
}

typedef _NewPassword = ({
  String password,
  bool biometric,
  bool sync,
  String code,
});

/// Az eszköz lehetőségei és a kulcs jelenlegi helye (a jelszó űrlap
/// kezdőállapotához).
typedef _DeviceOptions = ({
  bool canBiometric,
  bool canSync,
  bool remembered,
  bool synced,
});

Future<_DeviceOptions> _deviceOptions(WidgetRef ref, ProjectNote note) async {
  final actions = ref.read(noteLockActionsProvider);
  final can = await ref.read(biometricGateProvider).available();
  return (
    canBiometric: can,
    canSync:
        can &&
        ref.read(noteKeyStoreProvider).canSync &&
        ref.read(myLimitsProvider).noteKeySync,
    remembered: await actions.hasDeviceKey(note),
    synced: await actions.isKeySynced(note),
  );
}

/// iCloud-kulcskarikás szinkronizálás kapcsolója a biometria alatt.
class _SyncOption extends StatelessWidget {
  const _SyncOption({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      value: value,
      title: Text(l10n.noteSyncOption, style: theme.textTheme.bodyMedium),
      subtitle: Text(l10n.noteSyncHint, style: theme.textTheme.bodySmall),
      onChanged: (v) => onChanged(v ?? false),
    );
  }
}

String _resetError(AppLocalizations l10n, Object e) {
  final err = NoteResetException.from(e);
  return switch (err.error) {
    NoteResetError.wrongCode => l10n.noteResetWrongCode,
    NoteResetError.expired => l10n.noteResetExpired,
    NoteResetError.tooManyAttempts => l10n.noteResetTooMany,
    NoteResetError.noEmail => l10n.noteResetNoEmail,
    NoteResetError.mailFailed => l10n.noteResetMailFailed,
    NoteResetError.other => l10n.noteResetFailed(err.detail),
  };
}

/// Új jelszó (kétszer) és a kulcskarikára mentés; visszaállításnál előtte
/// az e-mailben kapott kód.
class _NewPasswordForm extends StatefulWidget {
  const _NewPasswordForm({
    required this.title,
    this.message,
    this.askCode = false,
    this.device = (
      canBiometric: false,
      canSync: false,
      remembered: false,
      synced: false,
    ),
  });

  final String title;
  final String? message;
  final bool askCode;
  final _DeviceOptions device;

  @override
  State<_NewPasswordForm> createState() => _NewPasswordFormState();
}

class _NewPasswordFormState extends State<_NewPasswordForm> {
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  late bool _biometric = widget.device.remembered;
  late bool _sync = widget.device.synced;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    final l10n = context.l10n;
    final p = _password.text;
    final error = p.length < _minLength
        ? l10n.notePasswordTooShort
        : p != _confirm.text
        ? l10n.notePasswordMismatch
        : null;
    if (error != null || (widget.askCode && _code.text.trim().isEmpty)) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop<_NewPassword>(context, (
      password: p,
      biometric: _biometric,
      sync: _biometric && _sync,
      code: _code.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return AdaptiveForm(
      title: Text(widget.title),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.message != null) ...[
                Text(widget.message!, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 12),
              ],
              if (widget.askCode) ...[
                TextField(
                  key: const Key('noteResetCode'),
                  controller: _code,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    hintText: l10n.noteResetCode,
                    prefixIcon: const Icon(Icons.pin_outlined),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                key: const Key('noteNewPassword'),
                controller: _password,
                autofocus: !widget.askCode,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  hintText: widget.askCode
                      ? l10n.noteResetNewPassword
                      : l10n.notePassword,
                  prefixIcon: const Icon(Icons.key_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('noteConfirmPassword'),
                controller: _confirm,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  hintText: l10n.notePasswordConfirm,
                  prefixIcon: const Icon(Icons.key_rounded),
                  errorText: _error,
                ),
                onSubmitted: (_) => _submit(),
              ),
              if (widget.device.canBiometric)
                CheckboxListTile(
                  key: const Key('noteNewRemember'),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _biometric,
                  title: Text(
                    l10n.noteBiometricOption,
                    style: theme.textTheme.bodyMedium,
                  ),
                  onChanged: (v) => setState(() => _biometric = v ?? false),
                ),
              if (widget.device.canSync && _biometric)
                _SyncOption(
                  key: const Key('noteNewSync'),
                  value: _sync,
                  onChanged: (v) => setState(() => _sync = v),
                ),
            ],
          ),
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('notePasswordSave'),
          onPressed: _submit,
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}
