import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/note_lock_providers.dart';

/// A feloldott jegyzetek automatikus visszazárása:
/// - [NoteKeys.idleTimeout] ideig tartó inaktivitás után (a háttérben
///   töltött idő is számít, visszatéréskor ellenőrizzük);
/// - amikor elhagyod a jegyzetet (más oldalra navigálsz).
class NoteAutoLock extends ConsumerStatefulWidget {
  const NoteAutoLock({super.key, required this.router, required this.child});

  final GoRouter router;
  final Widget child;

  @override
  ConsumerState<NoteAutoLock> createState() => _NoteAutoLockState();
}

class _NoteAutoLockState extends ConsumerState<NoteAutoLock>
    with WidgetsBindingObserver {
  NoteKeys get _keys => ref.read(noteKeysProvider.notifier);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(_onKey);
    widget.router.routerDelegate.addListener(_onRoute);
  }

  @override
  void didUpdateWidget(NoteAutoLock old) {
    super.didUpdateWidget(old);
    if (old.router != widget.router) {
      old.router.routerDelegate.removeListener(_onRoute);
      widget.router.routerDelegate.addListener(_onRoute);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    HardwareKeyboard.instance.removeHandler(_onKey);
    widget.router.routerDelegate.removeListener(_onRoute);
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    _keys.touch();
    return false;
  }

  /// Az aktuális útvonal jegyzete (`/project/:id/note/:noteId`), ha van.
  String? _currentNoteId() {
    final segments =
        widget.router.routerDelegate.currentConfiguration.uri.pathSegments;
    return segments.length == 4 &&
            segments[0] == 'project' &&
            segments[2] == 'note'
        ? segments[3]
        : null;
  }

  void _onRoute() => _keys.lockAll(except: _currentNoteId());

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _keys.checkIdle();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (_) => _keys.touch(),
    onPointerSignal: (_) => _keys.touch(),
    child: widget.child,
  );
}
