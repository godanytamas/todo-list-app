import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_quill/quill_delta.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../core/settings/app_preferences.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/actions_menu.dart';
import '../../../core/widgets/breakpoints.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/rich_text_editor.dart';
import '../../goals/presentation/daily_goal_chip.dart';
import '../../navigation/presentation/app_shell.dart';
import '../../projects/application/projects_providers.dart';
import '../../projects/presentation/widgets/project_breadcrumb.dart';
import '../../sync/application/connectivity.dart';
import '../../sync/presentation/sync_indicator.dart';
import '../../subscription/application/subscription_providers.dart';
import '../application/live_providers.dart';
import '../application/note_lock_providers.dart';
import '../application/notes_providers.dart';
import '../data/live/live_document.dart';
import '../data/live/note_edit_lock.dart';
import '../data/live/note_live_session.dart';
import '../data/notes_repository.dart';
import '../domain/project_note.dart';
import 'note_actions.dart';
import 'widgets/live_presence.dart';
import 'widgets/note_lock_ui.dart';
import '../../projects/presentation/widgets/project_view.dart';

/// Egy jegyzet teljes képernyőn: a fejléc mutatja, hol vagy (vissza •
/// Projekt / Jegyzet), alatta a formázható szerkesztő. Zárolt jegyzetnél
/// előbb a feloldó képernyő jelenik meg. A változások automatikusan
/// mentődnek.
class NoteScreen extends ConsumerWidget {
  const NoteScreen({super.key, required this.projectId, required this.noteId});

  final String projectId;
  final String noteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final project = ref.watch(projectProvider(projectId));
    final async = ref.watch(noteProvider(noteId));
    final note = async.value;
    final keys = ref.watch(noteKeysProvider);
    void back() =>
        context.go(AppRoutes.projectSection(projectId, ProjectSection.notes));

    if (note == null || project == null) {
      return Scaffold(
        appBar: AppBar(
          leading: shellMenuButton(context),
          actions: appBarActions(),
        ),
        body: async.isLoading || ref.watch(projectsProvider).isLoading
            ? const Center(child: CircularProgressIndicator())
            : EmptyState(icon: Icons.search_off, title: l10n.noteUntitled),
      );
    }

    final key = keys[note.id];
    final closed = note.isLocked && key == null;
    return Scaffold(
      appBar: AppBar(
        leading: shellMenuButton(context),
        titleSpacing: Breakpoints.isWide(context) ? null : 8,
        title: ProjectBreadcrumb(
          project: project,
          subtitle: note.title.isEmpty ? l10n.noteUntitled : note.title,
          onBack: back,
          // Szinkronban van-e a jegyzet (a felső sáv helyett).
          subtitleTrailing: NoteSyncIndicator(noteId: note.id),
        ),
        actions: appBarActions([
          ActionsMenuButton(
            key: const Key('noteScreenMenu'),
            actions: noteMenuActions(
              context,
              ref,
              note,
              onDeleted: () => context.go(AppRoutes.archivedNotes(projectId)),
              onArchived: back,
            ),
          ),
        ]),
      ),
      body: _withArchivedBanner(
        context,
        ref,
        note,
        closed
            ? SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: LockedNoteView(note: note),
              )
            : project.readOnlyForMe
            ? _NoteEditor(
                // Csak olvasható projekt (free csomag korlátja fölött).
                key: ValueKey('editor-${note.id}-readonly'),
                note: note,
                noteKey: key,
                readOnly: true,
              )
            : note.isLocked
            ? _NoteEditor(
                // Feloldáskor (vagy másik jegyzetre váltva) új szerkesztő.
                key: ValueKey('editor-${note.id}-locked'),
                note: note,
                noteKey: key,
              )
            : note.isPrivate
            ? _NoteEditor(
                // Privát jegyzet: csak a szerzője látja, nincs közös munka.
                key: ValueKey('editor-${note.id}-private'),
                note: note,
                noteKey: null,
                editLock: false,
              )
            : !ref.watch(projectOwnerLimitsProvider(projectId)).liveEditing
            ? _NoteEditor(
                // Élő közös szerkesztés csak fizetős tulajdonos projektjében;
                // egyébként megosztott projektben szerkesztési zárral.
                key: ValueKey('editor-${note.id}-plain'),
                note: note,
                noteKey: null,
                editLock: project.isShared,
              )
            : _LiveNoteEditor(
                // Új korszaknál (zárolás/feloldás után) a szerkesztő maga
                // indít új közös munkamenetet (lásd didUpdateWidget), így
                // az offline mentés nem tünteti el a szerkesztőt.
                key: ValueKey('live-${note.id}'),
                note: note,
              ),
      ),
    );
  }

  /// Archivált jegyzet fölött egy sáv jelzi az állapotot, visszaállító
  /// gombbal.
  Widget _withArchivedBanner(
    BuildContext context,
    WidgetRef ref,
    ProjectNote note,
    Widget body,
  ) {
    if (!note.archived) return body;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return Column(
      children: [
        Material(
          key: const Key('noteArchivedBanner'),
          color: theme.colorScheme.surfaceContainerHigh,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
            child: Row(
              children: [
                Icon(
                  Icons.archive_outlined,
                  size: 20,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(l10n.noteArchivedBanner)),
                TextButton(
                  key: const Key('noteBannerRestore'),
                  onPressed: () =>
                      setNoteArchived(context, ref, note, archived: false),
                  child: Text(l10n.noteRestore),
                ),
              ],
            ),
          ),
        ),
        Expanded(child: body),
      ],
    );
  }
}

quill.Document _documentFrom(String? content) {
  if (content == null || content.isEmpty) return quill.Document();
  try {
    return quill.Document.fromJson(jsonDecode(content) as List);
  } catch (_) {
    return quill.Document()..insert(0, content);
  }
}

String _plainOf(String json) => notePlainText(json).replaceAll(softBreak, '\n');

/// A szerkesztő oldalbehúzása: széles képernyőn ott kezdődik a szöveg,
/// ahol a fejlécben a projekt ikonja (a 40 px-es vissza gomb és 4 px rés
/// után), keskenyen 16 px.
double _editorSide(BuildContext context) =>
    Breakpoints.isWide(context) ? 60.0 : 16.0;

/// Nyílt (nem titkosított) jegyzet valós idejű közös szerkesztése: a
/// változások a Realtime Database-en át azonnal (kötegelve) eljutnak a
/// többiekhez, és senki módosítása nem írja felül a másikét. A végleges
/// tartalom a Firestore jegyzetbe mentődik.
///
/// Ha az élő csatorna nem érhető el (például nincs internet a
/// megnyitáskor), a hagyományos szerkesztő nyílik meg.
class _LiveNoteEditor extends ConsumerStatefulWidget {
  const _LiveNoteEditor({super.key, required this.note});

  final ProjectNote note;

  @override
  ConsumerState<_LiveNoteEditor> createState() => _LiveNoteEditorState();
}

class _LiveNoteEditorState extends ConsumerState<_LiveNoteEditor> {
  final _focus = FocusNode();
  final _scroll = ScrollController();
  final _editorStateKey = GlobalKey<quill.EditorState>();
  late final NotesRepository _repo;
  NoteLiveSession? _session;
  quill.QuillController? _controller;
  LiveDocument? _document;
  StreamSubscription<List<LivePresence>>? _presenceSub;
  List<LivePresence> _people = const [];
  bool _failed = false;

  /// A fejléc szinkron jelzése: van-e még ki nem jutott változás.
  late final DocLocalBusy _busy = ref.read(
    docLocalBusyProvider('notes/${widget.note.id}').notifier,
  );
  VoidCallback? _busyListener;

  void _unwatchBusy() {
    final listener = _busyListener;
    if (listener != null) _session?.hasPendingChanges.removeListener(listener);
    _busyListener = null;
    final busy = _busy;
    // Build / dispose közben nem módosítható provider.
    scheduleMicrotask(() => busy.set(false));
  }

  @override
  void initState() {
    super.initState();
    _repo = ref.read(notesRepositoryProvider);
    // A dispose-ban már nem olvasható provider: most kérjük el.
    _busy;
    // Ha tudjuk, hogy nincs kapcsolat, nem várunk az élő csatornára: a
    // hagyományos szerkesztő azonnal megnyílik.
    _failed = ref.read(onlineProvider).value == false;
    if (!_failed) unawaited(_start());
  }

  @override
  void didUpdateWidget(_LiveNoteEditor old) {
    super.didUpdateWidget(old);
    // Új korszak (pl. zárolás után, vagy a tartalom az élő csatornán
    // kívül változott): új közös munkamenet. A tartalék (offline)
    // szerkesztő a helyén marad, és tovább ment.
    if (_failed || widget.note.liveEpoch == old.note.liveEpoch) return;
    _restart();
  }

  void _restart() {
    _unwatchBusy();
    unawaited(_presenceSub?.cancel());
    _presenceSub = null;
    unawaited(_session?.dispose());
    _session = null;
    _document?.onLocalChange = null;
    _document = null;
    final old = _controller;
    _controller = null;
    if (old != null) {
      old.removeListener(_onSelection);
      // Az aktuális képkocka még használhatja.
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
    setState(() => _people = const []);
    unawaited(_start());
  }

  Future<void> _start() async {
    final note = widget.note;
    final uid = ref.read(currentUidProvider);
    if (uid == null) return;
    final epoch = note.liveEpoch;
    NoteLiveSession? session;
    final Delta initial;
    try {
      session = NoteLiveSession(
        database: ref.read(liveDatabaseProvider),
        noteId: note.id,
        uid: uid,
        name: ref.read(liveDisplayNameProvider),
        prefs: ref.read(sharedPreferencesProvider),
        saver: (rev, doc) {
          final json = jsonEncode(doc.toJson());
          return _repo.saveLive(
            note.id,
            rev: rev,
            epoch: epoch,
            content: json,
            plain: _plainOf(json),
          );
        },
        onRemoteChange: _applyRemote,
        currentDocument: () => _document?.toDelta() ?? Delta(),
      );
      final started = session;
      initial = await ref
          .read(liveAccessProvider)
          .run(
            note.id,
            () => started.start(
              // A Quill által normalizált tartalom (záró sortöréssel).
              firestoreDocument: _documentFrom(note.content).toDelta(),
              firestoreRev: note.liveRev,
              epoch: epoch,
            ),
          )
          .timeout(const Duration(seconds: 8));
    } catch (e) {
      debugPrint('Élő szerkesztés nem indult: $e');
      unawaited(session?.dispose());
      if (mounted) setState(() => _failed = true);
      return;
    }
    if (!mounted || widget.note.liveEpoch != epoch || _session != null) {
      // Közben újraindult (új korszak) vagy megszűnt.
      unawaited(session.dispose());
      return;
    }
    _session = session;
    void reportBusy() => _busy.set(session!.hasPendingChanges.value);
    _busyListener = reportBusy;
    session.hasPendingChanges.addListener(reportBusy);
    reportBusy();
    _attach(LiveDocument.fromDelta(initial));
    _presenceSub = session.presence.listen((people) {
      if (mounted) setState(() => _people = people);
    });
    setState(() => _people = session!.presenceNow);
  }

  void _attach(LiveDocument document) {
    _document = document..onLocalChange = _session!.localChange;
    final controller = _controller;
    if (controller == null) {
      _controller = plainPasteController(document: document)
        ..addListener(_onSelection);
    } else {
      controller.document = document;
    }
  }

  void _onSelection() {
    final sel = _controller?.selection;
    if (sel == null || !sel.isValid) return;
    _session?.updateSelection(sel.start, sel.end);
  }

  /// Egy másik szerkesztő változása. Ha a szerkesztő valamiért nem tudja
  /// alkalmazni, a közös állapotból újraépítjük a dokumentumot.
  void _applyRemote(Delta change) {
    final controller = _controller;
    if (controller == null) return;
    try {
      controller.compose(
        change,
        controller.selection,
        quill.ChangeSource.remote,
      );
    } catch (e) {
      debugPrint('Távoli változás nem alkalmazható: $e');
      final expected = _session?.expectedDocument;
      if (expected != null) _attach(LiveDocument.fromDelta(expected));
    }
  }

  @override
  void dispose() {
    _unwatchBusy();
    unawaited(_presenceSub?.cancel());
    unawaited(_session?.dispose());
    _document?.onLocalChange = null;
    _controller?.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return _NoteEditor(note: widget.note, noteKey: null);
    }
    final controller = _controller;
    if (controller == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final theme = Theme.of(context);
    final side = _editorSide(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: richFieldFill(theme),
          child: RichTextToolbar(
            controller: controller,
            focusNode: _focus,
            padding: EdgeInsets.symmetric(horizontal: side - 8),
          ),
        ),
        LivePresenceBar(
          people: _people,
          padding: EdgeInsets.fromLTRB(side, 8, side, 0),
        ),
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(
                child: RichTextEditor(
                  editorKey: const Key('noteEditor'),
                  editorStateKey: _editorStateKey,
                  controller: controller,
                  focusNode: _focus,
                  scrollController: _scroll,
                  placeholder: context.l10n.noteContentHint,
                  expands: true,
                  padding: EdgeInsets.fromLTRB(side, 16, side, 48),
                ),
              ),
              if (_people.isNotEmpty)
                Positioned.fill(
                  child: RemoteCursors(
                    editorKey: _editorStateKey,
                    people: _people,
                    repaint: Listenable.merge([controller, _scroll]),
                    labelStyle: theme.textTheme.labelSmall ?? const TextStyle(),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Titkosított (jelszóval zárolt) jegyzet szerkesztője, illetve tartalék
/// szerkesztő, ha az élő csatorna nem érhető el ([offline]).
///
/// Zárolt jegyzetnél szerkesztési zár védi a tartalmat: egyszerre csak egy
/// ember szerkesztheti, a többiek olvasható nézetben látják, ki dolgozik
/// rajta, és a mentett változásokat. Ha felszabadul, automatikusan
/// átvehetik (a legfrissebb tartalommal).
class _NoteEditor extends ConsumerStatefulWidget {
  const _NoteEditor({
    super.key,
    required this.note,
    required this.noteKey,
    bool? editLock,
    this.readOnly = false,
  }) : editLock = editLock ?? noteKey != null;

  final ProjectNote note;

  /// Egyszerre csak egy ember szerkesztheti (szerkesztési zár). Zárolt
  /// jegyzetnél mindig, nyílt jegyzetnél akkor, ha nincs élő szerkesztés.
  final bool editLock;

  /// Csak olvasható (pl. a free csomag korlátja fölötti projektben).
  final bool readOnly;

  /// A zárolt jegyzet kulcsa (nyílt jegyzetnél null). A szerkesztő
  /// megnyitásakor rögzítjük, így a visszazárás után is el tudja menteni
  /// az utolsó változást.
  final Uint8List? noteKey;

  @override
  ConsumerState<_NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends ConsumerState<_NoteEditor> {
  late final quill.QuillController _controller;
  late final NotesRepository _repo;
  final _focus = FocusNode();
  final _scroll = ScrollController();
  StreamSubscription<quill.DocChange>? _changes;
  StreamSubscription<EditLockHolder?>? _holderSub;
  NoteEditLock? _lock;
  EditLockHolder? _holder;
  Timer? _debounce;
  String _saved = '';

  /// Szerkeszthető-e most (zárolt jegyzetnél csak a zár birtokában).
  bool _canEdit = true;

  static const _saveDelay = Duration(milliseconds: 800);

  bool get _usesLock => widget.editLock && !widget.readOnly;

  @override
  void initState() {
    super.initState();
    _repo = ref.read(notesRepositoryProvider);
    _controller = plainPasteController(
      document: _documentFrom(_open(widget.note)),
    );
    _listenChanges();
    if (widget.readOnly) {
      _canEdit = false;
      _controller.readOnly = true;
    } else if (_usesLock) {
      _canEdit = false;
      _controller.readOnly = true;
      unawaited(_startLock());
    }
  }

  String? _open(ProjectNote note) {
    final key = widget.noteKey;
    return key == null ? note.content : NotesRepository.open(note, key);
  }

  void _listenChanges() {
    unawaited(_changes?.cancel());
    _saved = _json();
    _changes = _controller.document.changes.listen((change) {
      if (change.source != quill.ChangeSource.local || !_canEdit) return;
      _debounce?.cancel();
      _debounce = Timer(_saveDelay, () => unawaited(_save()));
    });
  }

  /// A tartalom cseréje (a zár átvételekor vagy olvasható nézetben, amikor
  /// a szerkesztő elmentette a változásait).
  void _replaceContent(ProjectNote note) {
    final content = _open(note);
    if (content == null) return;
    final doc = _documentFrom(content);
    if (jsonEncode(doc.toDelta().toJson()) == _json()) return;
    final offset = _controller.selection.baseOffset.clamp(0, doc.length - 1);
    _controller
      ..document = doc
      ..updateSelection(
        TextSelection.collapsed(offset: offset),
        quill.ChangeSource.silent,
      );
    _listenChanges();
  }

  Future<void> _startLock() async {
    final uid = ref.read(currentUidProvider);
    if (uid == null) return;
    final NoteEditLock lock;
    try {
      final db = ref.read(liveDatabaseProvider);
      lock = NoteEditLock(
        database: db,
        noteId: widget.note.id,
        uid: uid,
        name: ref.read(liveDisplayNameProvider),
      );
      await ref
          .read(liveAccessProvider)
          .run(
            widget.note.id,
            () => db.ref('${LivePaths.live(widget.note.id)}/editor').get(),
          )
          .timeout(const Duration(seconds: 8));
    } catch (e) {
      // Nincs élő csatorna: zár nélkül szerkeszthető (mint korábban).
      debugPrint('Szerkesztési zár nem érhető el: $e');
      if (mounted) _setEditable(true);
      return;
    }
    if (!mounted) return;
    _lock = lock;
    _holderSub = lock.watch().listen((holder) {
      if (!mounted) return;
      setState(() => _holder = holder);
      if (!lock.isHeld && (holder == null || holder.uid == uid)) {
        unawaited(_tryAcquire());
      }
    });
  }

  bool _acquiring = false;

  Future<void> _tryAcquire() async {
    final lock = _lock;
    if (lock == null || _acquiring || lock.isHeld) return;
    _acquiring = true;
    try {
      if (!await lock.acquire() || !mounted) return;
      // A legfrissebb mentett tartalomból folytatjuk.
      final fresh = await _repo.fetch(widget.note.id);
      if (!mounted) return;
      if (fresh != null) _replaceContent(fresh);
      _setEditable(true);
    } finally {
      _acquiring = false;
    }
  }

  void _setEditable(bool on) {
    setState(() {
      _canEdit = on;
      _controller.readOnly = !on;
    });
  }

  @override
  void didUpdateWidget(_NoteEditor old) {
    super.didUpdateWidget(old);
    // Olvasható nézetben a mentett változások azonnal megjelennek.
    if (!_canEdit &&
        (widget.note.sealed != old.note.sealed ||
            widget.note.content != old.note.content)) {
      _replaceContent(widget.note);
    }
  }

  String _json() => jsonEncode(_controller.document.toDelta().toJson());

  Future<void> _save() async {
    if (!_canEdit) return;
    final json = _json();
    if (json == _saved) return;
    _saved = json;
    await _repo.saveContent(
      widget.note,
      content: json,
      plain: _plainOf(json),
      key: widget.noteKey,
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    final lock = _lock;
    final saving = _save();
    // A zárat csak a mentés után engedjük el, hogy a következő szerkesztő
    // már a friss tartalmat kapja.
    unawaited(
      saving
          .catchError((Object _) {})
          .whenComplete(() => lock?.release() ?? Future<void>.value()),
    );
    unawaited(_holderSub?.cancel());
    unawaited(_changes?.cancel());
    _controller.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final side = _editorSide(context);
    final holder = _holder;
    final uid = ref.watch(currentUidProvider);
    final lockedByOther =
        _usesLock && !_canEdit && holder != null && holder.uid != uid;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_canEdit)
          Material(
            color: richFieldFill(theme),
            child: RichTextToolbar(
              controller: _controller,
              focusNode: _focus,
              padding: EdgeInsets.symmetric(horizontal: side - 8),
            ),
          ),
        if (lockedByOther)
          _EditorBanner(
            key: const Key('noteEditLockBanner'),
            icon: Icons.edit_note,
            leading: CollaboratorAvatar(uid: holder.uid, name: holder.name),
            text: context.l10n.noteEditLockedBy(holder.name),
            padding: side,
          ),
        Expanded(
          child: RichTextEditor(
            editorKey: const Key('noteEditor'),
            controller: _controller,
            focusNode: _focus,
            scrollController: _scroll,
            placeholder: context.l10n.noteContentHint,
            expands: true,
            padding: EdgeInsets.fromLTRB(side, 16, side, 48),
          ),
        ),
      ],
    );
  }
}

/// Tájékoztató sáv a szerkesztő fölött.
class _EditorBanner extends StatelessWidget {
  const _EditorBanner({
    super.key,
    required this.icon,
    required this.text,
    required this.padding,
    this.leading,
  });

  final IconData icon;
  final String text;
  final double padding;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: scheme.secondaryContainer.withValues(alpha: 0.6),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: padding, vertical: 10),
        child: Row(
          children: [
            leading ?? Icon(icon, size: 20, color: scheme.onSecondaryContainer),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSecondaryContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
