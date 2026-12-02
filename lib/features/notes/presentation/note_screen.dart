import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/actions_menu.dart';
import '../../../core/widgets/breakpoints.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/rich_text_editor.dart';
import '../../goals/presentation/daily_goal_chip.dart';
import '../../navigation/presentation/app_shell.dart';
import '../../projects/application/projects_providers.dart';
import '../../projects/presentation/widgets/project_breadcrumb.dart';
import '../application/note_lock_providers.dart';
import '../application/notes_providers.dart';
import '../data/notes_repository.dart';
import '../domain/project_note.dart';
import 'note_actions.dart';
import 'widgets/note_lock_ui.dart';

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
    void back() => context.go(AppRoutes.project(projectId));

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
        ),
        actions: appBarActions([
          ActionsMenuButton(
            key: const Key('noteScreenMenu'),
            actions: noteMenuActions(context, ref, note, onDeleted: back),
          ),
        ]),
      ),
      body: closed
          ? SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: LockedNoteView(note: note),
            )
          : _NoteEditor(
              // Feloldáskor (vagy másik jegyzetre váltva) új szerkesztő.
              key: ValueKey('editor-${note.id}-${note.isLocked}'),
              note: note,
              noteKey: key,
            ),
    );
  }
}

class _NoteEditor extends ConsumerStatefulWidget {
  const _NoteEditor({super.key, required this.note, required this.noteKey});

  final ProjectNote note;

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
  Timer? _debounce;
  String _saved = '';

  static const _saveDelay = Duration(milliseconds: 800);

  @override
  void initState() {
    super.initState();
    _repo = ref.read(notesRepositoryProvider);
    final key = widget.noteKey;
    final content = key == null
        ? widget.note.content
        : NotesRepository.open(widget.note, key);
    _controller = quill.QuillController(
      document: _document(content),
      selection: const TextSelection.collapsed(offset: 0),
    );
    _saved = _json();
    _changes = _controller.document.changes.listen((_) {
      _debounce?.cancel();
      _debounce = Timer(_saveDelay, _save);
    });
  }

  static quill.Document _document(String? content) {
    if (content == null || content.isEmpty) return quill.Document();
    try {
      return quill.Document.fromJson(jsonDecode(content) as List);
    } catch (_) {
      return quill.Document()..insert(0, content);
    }
  }

  String _json() => jsonEncode(_controller.document.toDelta().toJson());

  void _save() {
    final json = _json();
    if (json == _saved) return;
    _saved = json;
    unawaited(
      _repo.saveContent(
        widget.note,
        content: json,
        plain: _controller.document.toPlainText().replaceAll(softBreak, '\n'),
        key: widget.noteKey,
      ),
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _save();
    unawaited(_changes?.cancel());
    _controller.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wide = Breakpoints.isWide(context);
    // A szöveg ott kezdődik, ahol a fejlécben a projekt ikonja: széles
    // képernyőn a cím 16 px-nél, előtte a 40 px-es vissza gomb és 4 px rés.
    final side = wide ? 60.0 : 16.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: richFieldFill(theme),
          child: RichTextToolbar(
            controller: _controller,
            focusNode: _focus,
            padding: EdgeInsets.symmetric(horizontal: side - 8),
          ),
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
