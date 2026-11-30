import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/widgets/dialogs.dart';
import '../../application/folder_lock_actions.dart';
import '../../application/folder_lock_providers.dart';
import '../../domain/project_list.dart';

const _minLength = 4;

/// A zárolt mappa helyén: jelszó mező, Face ID / Touch ID, feloldás,
/// elfelejtett jelszó.
class LockedFolderView extends ConsumerStatefulWidget {
  const LockedFolderView({super.key, required this.list});

  final ProjectList list;

  @override
  ConsumerState<LockedFolderView> createState() => _LockedFolderViewState();
}

class _LockedFolderViewState extends ConsumerState<LockedFolderView> {
  final _password = TextEditingController();
  bool _biometric = false;
  bool _sync = false;
  bool _canBiometric = false;
  bool _canSync = false;
  bool _hasDeviceKey = false;
  bool _wrong = false;
  bool _busy = false;

  FolderLockActions get _actions => ref.read(folderLockActionsProvider);

  @override
  void initState() {
    super.initState();
    unawaited(_loadDeviceState());
  }

  Future<void> _loadDeviceState() async {
    final can = await ref.read(biometricGateProvider).available();
    final hasKey = await _actions.hasDeviceKey(widget.list);
    final synced = await _actions.isKeySynced(widget.list);
    final canSync = ref.read(folderKeyStoreProvider).canSync;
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
      widget.list,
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
      widget.list,
      context.l10n.folderBiometricReason(widget.list.name),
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
            key: const Key('lockedFolder'),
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
                l10n.folderLocked,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                l10n.folderLockedHint,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              if (_hasDeviceKey) ...[
                FilledButton.icon(
                  key: const Key('folderUnlockBiometric'),
                  icon: const Icon(Icons.fingerprint_rounded),
                  label: Text(l10n.folderUnlockBiometric),
                  onPressed: () => unawaited(_unlockBiometric()),
                ),
                const SizedBox(height: 16),
              ],
              TextField(
                key: const Key('folderPassword'),
                controller: _password,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  hintText: l10n.folderPassword,
                  prefixIcon: const Icon(Icons.key_rounded),
                  errorText: _wrong ? l10n.folderWrongPassword : null,
                ),
                onChanged: (_) {
                  if (_wrong) setState(() => _wrong = false);
                },
                onSubmitted: (_) => unawaited(_unlock()),
              ),
              if (_canBiometric)
                CheckboxListTile(
                  key: const Key('folderRemember'),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _biometric,
                  title: Text(
                    l10n.folderBiometricOption,
                    style: theme.textTheme.bodyMedium,
                  ),
                  onChanged: (v) => setState(() => _biometric = v ?? false),
                ),
              if (_canSync && _biometric)
                _SyncOption(
                  key: const Key('folderSync'),
                  value: _sync,
                  onChanged: (v) => setState(() => _sync = v),
                ),
              const SizedBox(height: 8),
              (_hasDeviceKey ? OutlinedButton.icon : FilledButton.icon)(
                key: const Key('folderUnlock'),
                icon: _busy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.lock_open_rounded),
                label: Text(l10n.folderUnlock),
                onPressed: _busy ? null : () => unawaited(_unlock()),
              ),
              const SizedBox(height: 4),
              TextButton(
                key: const Key('folderForgot'),
                onPressed: () =>
                    unawaited(forgotFolderPassword(context, ref, widget.list)),
                child: Text(l10n.folderForgotPassword),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Jelszó beállítása vagy módosítása (módosítani csak feloldott mappán
/// lehet, ezt a menü biztosítja).
Future<void> setFolderPassword(
  BuildContext context,
  WidgetRef ref,
  ProjectList list,
) async {
  final l10n = context.l10n;
  final device = await _deviceOptions(ref, list);
  if (!context.mounted) return;
  final result = await showAdaptiveForm<_NewPassword>(
    context,
    builder: (_) => _NewPasswordForm(
      title: list.isLocked ? l10n.folderChangePassword : l10n.folderSetPassword,
      device: device,
    ),
  );
  if (result == null) return;
  final actions = ref.read(folderLockActionsProvider);
  var escrowed = true;
  if (list.lock?.encrypted ?? false) {
    await actions.changePassword(
      list,
      result.password,
      biometric: result.biometric,
      sync: result.sync,
    );
  } else {
    escrowed = await actions.enable(
      list,
      result.password,
      biometric: result.biometric,
      sync: result.sync,
    );
  }
  if (!context.mounted) return;
  showSnack(
    context,
    escrowed ? l10n.folderPasswordSaved : l10n.folderEscrowFailed,
  );
}

/// Jelszóvédelem kikapcsolása (csak feloldott mappán).
Future<void> removeFolderPassword(WidgetRef ref, ProjectList list) =>
    ref.read(folderLockActionsProvider).disable(list);

/// Elfelejtett jelszó: kód küldése e-mailben, majd a kóddal új jelszó.
Future<void> forgotFolderPassword(
  BuildContext context,
  WidgetRef ref,
  ProjectList list,
) async {
  final l10n = context.l10n;
  final ok = await showConfirmDialog(
    context,
    title: l10n.folderResetTitle,
    message: l10n.folderResetMessage,
    confirmLabel: l10n.folderResetSend,
    destructive: false,
  );
  if (!ok || !context.mounted) return;
  final service = ref.read(folderResetServiceProvider);
  final String email;
  try {
    email = await service.requestCode(list.id);
  } catch (e) {
    if (context.mounted) showSnack(context, _resetError(l10n, e));
    return;
  }
  final device = await _deviceOptions(ref, list);
  if (!context.mounted) return;
  final result = await showAdaptiveForm<_NewPassword>(
    context,
    builder: (_) => _NewPasswordForm(
      title: l10n.folderResetTitle,
      message: l10n.folderResetSent(email),
      askCode: true,
      device: device,
    ),
  );
  if (result == null) return;
  try {
    await ref
        .read(folderLockActionsProvider)
        .resetWithCode(
          list,
          result.code,
          result.password,
          biometric: result.biometric,
          sync: result.sync,
        );
  } catch (e) {
    if (context.mounted) showSnack(context, _resetError(l10n, e));
    return;
  }
  if (context.mounted) showSnack(context, l10n.folderResetDone);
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

Future<_DeviceOptions> _deviceOptions(WidgetRef ref, ProjectList list) async {
  final actions = ref.read(folderLockActionsProvider);
  final can = await ref.read(biometricGateProvider).available();
  return (
    canBiometric: can,
    canSync: can && ref.read(folderKeyStoreProvider).canSync,
    remembered: await actions.hasDeviceKey(list),
    synced: await actions.isKeySynced(list),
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
      title: Text(l10n.folderSyncOption, style: theme.textTheme.bodyMedium),
      subtitle: Text(l10n.folderSyncHint, style: theme.textTheme.bodySmall),
      onChanged: (v) => onChanged(v ?? false),
    );
  }
}

String _resetError(AppLocalizations l10n, Object e) {
  final err = FolderResetException.from(e);
  return switch (err.error) {
    FolderResetError.wrongCode => l10n.folderResetWrongCode,
    FolderResetError.expired => l10n.folderResetExpired,
    FolderResetError.tooManyAttempts => l10n.folderResetTooMany,
    FolderResetError.noEmail => l10n.folderResetNoEmail,
    FolderResetError.mailFailed => l10n.folderResetMailFailed,
    FolderResetError.other => l10n.folderResetFailed(err.detail),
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
        ? l10n.folderPasswordTooShort
        : p != _confirm.text
        ? l10n.folderPasswordMismatch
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
                  key: const Key('folderResetCode'),
                  controller: _code,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    hintText: l10n.folderResetCode,
                    prefixIcon: const Icon(Icons.pin_outlined),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                key: const Key('folderNewPassword'),
                controller: _password,
                autofocus: !widget.askCode,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  hintText: widget.askCode
                      ? l10n.folderResetNewPassword
                      : l10n.folderPassword,
                  prefixIcon: const Icon(Icons.key_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('folderConfirmPassword'),
                controller: _confirm,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  hintText: l10n.folderPasswordConfirm,
                  prefixIcon: const Icon(Icons.key_rounded),
                  errorText: _error,
                ),
                onSubmitted: (_) => _submit(),
              ),
              if (widget.device.canBiometric)
                CheckboxListTile(
                  key: const Key('folderNewRemember'),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _biometric,
                  title: Text(
                    l10n.folderBiometricOption,
                    style: theme.textTheme.bodyMedium,
                  ),
                  onChanged: (v) => setState(() => _biometric = v ?? false),
                ),
              if (widget.device.canSync && _biometric)
                _SyncOption(
                  key: const Key('folderNewSync'),
                  value: _sync,
                  onChanged: (v) => setState(() => _sync = v),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('folderPasswordSave'),
          onPressed: _submit,
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}
