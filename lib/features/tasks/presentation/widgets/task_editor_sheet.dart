import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:go_router/go_router.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/adaptive_pickers.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/adaptive_dropdown.dart';
import '../../../../core/widgets/breakpoints.dart';
import '../../../../core/widgets/dialogs.dart';
import '../../../projects/application/projects_providers.dart';
import '../../application/attachments.dart';
import '../../application/tasks_providers.dart';
import '../../domain/task_attachment.dart';
import 'attachments_section.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/recurrence.dart';
import '../../domain/reminder.dart';
import '../../../../core/widgets/tap_outside_unfocus.dart';
import '../../domain/subtask.dart';
import '../../domain/tag.dart';
import '../../domain/todo_task.dart';
import 'recurrence_picker.dart';
import 'reminder_picker.dart';
import 'notes_editor.dart';
import '../../../../core/widgets/rich_text_editor.dart' show openExternalLink;
import 'tag_input.dart';
import 'task_location_picker.dart';
import 'task_kind.dart';
import '../../../projects/domain/project_state.dart';
import '../../../../core/providers/firebase_providers.dart';
import '../../../activity/presentation/activity_list.dart';
import '../../../comments/presentation/task_comments.dart';
import '../../../sharing/presentation/member_label.dart';
import '../../../timetracking/presentation/task_time_section.dart';
import '../../../sync/presentation/sync_conflicts_sheet.dart';
import '../../data/task_sync.dart';

import 'package:firebase_kit/firebase_kit.dart' show FieldSync;

import '../../../releases/application/releases_providers.dart';
import '../../../releases/domain/release.dart';
import '../../../team/application/team_providers.dart';
import '../../../team/domain/team.dart';
import '../../../subscription/application/subscription_providers.dart';
import '../../../subscription/presentation/pro_gate.dart';
import '../../../../core/theme/app_font_sizes.dart';
import '../../../projects/presentation/widgets/project_view.dart';

/// Feladat létrehozása (kis felugró: cím és típus) vagy egy meglévő
/// feladat adatlapjának megnyitása (teljes képernyő).
Future<void> showTaskEditor(
  BuildContext context, {
  required String projectId,
  TodoTask? initial,
  String initialTitle = '',
  void Function(TodoTask task, bool done)? onDoneChanged,
}) async {
  if (initial != null) {
    openTask(context, initial);
    return;
  }
  await showAdaptiveForm<void>(
    context,
    builder: (_) =>
        NewTaskSheet(projectId: projectId, initialTitle: initialTitle),
  );
}

/// A feladat adatlapja teljes képernyőn (`/task/:id`).
///
/// Az oldal helyére vált (mint a jegyzetek), így a fejléc animál; a
/// vissza gomb oda tér vissza, ahonnan megnyitották.
void openTask(BuildContext context, TodoTask task) {
  final router = GoRouter.of(context);
  final here = router.routerDelegate.currentConfiguration.uri.toString();
  if (!here.startsWith('/task/')) taskReturnTo = here;
  router.go(AppRoutes.task(task.id));
}

/// Ahonnan az adatlapot megnyitották (null: közvetlen link).
String? taskReturnTo;

/// Vissza az adatlapról: oda, ahonnan jöttünk, különben a feladat helyére.
void leaveTask(BuildContext context, TodoTask task) {
  final to =
      taskReturnTo ??
      (task.projectId.isEmpty
          ? AppRoutes.projects
          : AppRoutes.projectSection(task.projectId, ProjectSection.tasks));
  taskReturnTo = null;
  GoRouter.of(context).go(to);
}

/// Új feladat: csak a cím és (projektben) a típus. Létrehozás után a
/// listában jelenik meg, a többi adat az adatlapon szerkeszthető.
class NewTaskSheet extends ConsumerStatefulWidget {
  const NewTaskSheet({
    super.key,
    required this.projectId,
    this.initialTitle = '',
  });

  final String projectId;
  final String initialTitle;

  @override
  ConsumerState<NewTaskSheet> createState() => _NewTaskSheetState();
}

class _NewTaskSheetState extends ConsumerState<NewTaskSheet> {
  late final _title = TextEditingController(text: widget.initialTitle);
  TaskType _type = TaskType.task;
  bool _titleError = false;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _create() {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = true);
      return;
    }
    final repo = ref.read(tasksRepositoryProvider);
    final task = TodoTask(
      id: repo.newId(),
      projectId: widget.projectId,
      title: title,
      type: widget.projectId.isEmpty ? TaskType.task : _type,
    );
    unawaited(repo.save(task, isNew: true));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final errorBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppTheme.controlRadius),
      borderSide: BorderSide(color: scheme.error, width: 1.5),
    );
    return AdaptiveForm(
      title: Text(l10n.taskNew),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const Key('taskTitleField'),
              controller: _title,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _create(),
              onChanged: (_) {
                if (_titleError) setState(() => _titleError = false);
              },
              decoration: InputDecoration(
                hintText: l10n.taskTitleHint,
                errorText: _titleError ? l10n.taskTitleRequired : null,
                errorBorder: errorBorder,
                focusedErrorBorder: errorBorder,
              ),
              style: AppTheme.taskFieldStyle(context),
            ),
            // Típus csak projekt feladatnál.
            if (widget.projectId.isNotEmpty) ...[
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final t in TaskType.values)
                    ChoiceChip(
                      key: Key('taskType-${t.name}'),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      avatar: Icon(
                        taskTypeIcon(t),
                        size: 16,
                        color: _type == t
                            ? AppTheme.chipForeground(context, true)
                            : taskTypeColor(t, scheme),
                      ),
                      label: Text(taskTypeLabel(t, l10n)),
                      labelStyle: TextStyle(
                        color: AppTheme.chipForeground(context, _type == t),
                      ),
                      showCheckmark: false,
                      selected: _type == t,
                      onSelected: (_) => setState(() => _type = t),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('taskCreate'),
          onPressed: _create,
          child: Text(l10n.commonCreate),
        ),
      ],
    );
  }
}

/// Egy feladat adatlapja (a [TaskScreen] törzse): balra a cím, leírás,
/// részfeladatok, csatolmányok, megjegyzések; széles képernyőn jobbra a
/// tulajdonságok. A módosítások a Mentés gombbal mentődnek; az
/// „Elvégezve”, „Lezárás” és „Újranyitás” azonnal.
/// Kilépés előtti ellenőrzés: ha van mentetlen módosítás, rákérdez.
class TaskEditorGuard {
  Future<bool> Function()? _confirm;

  /// Igaz, ha el lehet hagyni az oldalt (nincs mentetlen módosítás, vagy
  /// a felhasználó elvetette).
  Future<bool> confirmLeave() => _confirm?.call() ?? Future.value(true);
}

class TaskEditorSheet extends ConsumerStatefulWidget {
  const TaskEditorSheet({super.key, required this.task, this.guard});

  final TodoTask task;
  final TaskEditorGuard? guard;

  @override
  ConsumerState<TaskEditorSheet> createState() => _TaskEditorSheetState();
}

class _TaskEditorSheetState extends ConsumerState<TaskEditorSheet> {
  late final _title = TextEditingController(text: widget.task.title);
  late final _notes = NotesController(
    deltaJson: widget.task.notesDelta,
    plainText: widget.task.notes,
  );

  /// A feladat helye: projekt azonosító (üres: gyors lista).
  late String _projectId = widget.task.projectId;
  final _newSubtask = TextEditingController();

  late bool _urgent = widget.task.isUrgent;
  late Recurrence? _recurrence = widget.task.recurrence;
  late Reminder? _reminder = widget.task.reminder;
  late DateTime? _due = widget.task.dueDate;
  late bool _hasTime = widget.task.hasDueTime;
  late List<String> _tags = [...widget.task.tags];
  late List<Subtask> _subtasks = [...widget.task.subtasks];

  String get _taskId => widget.task.id;
  late List<TaskAttachment> _attachments = [...widget.task.attachments];

  /// A legutóbbi mentés óta feltöltött, illetve eltávolított fájlok: mentés
  /// nélkül bezárva a feltöltöttek törlődnek, mentéskor az eltávolítottak.
  final _uploaded = <TaskAttachment>[];
  final _removed = <TaskAttachment>[];
  int _uploading = 0;
  String? _attachError;
  late final AttachmentActions _files = ref.read(attachmentActionsProvider);
  late bool _isDone = widget.task.isDone;
  late bool _closed = widget.task.isClosed;
  late TaskType _type = widget.task.type;

  /// A választott köztes állapot (a kész állapotot az [_isDone] jelzi).
  late String? _stateId = widget.task.stateId;
  late String? _assigneeId = widget.task.assigneeId;
  late String? _releaseId = widget.task.releaseId;
  bool _titleError = false;

  /// A szerkesztés alapja: amiből a szerkesztő indult, illetve a legutóbbi
  /// mentés. A mentés ehhez képest csak a megváltozott részeket írja, és
  /// ebből derül ki, ha közben más is ugyanazt módosította.
  late TodoTask _saveBase = widget.task;

  /// A mentett állapot lenyomata; ettől eltérve van mentetlen módosítás.
  late String _baseline;
  bool _wasDirty = false;

  /// Elvetette a módosításokat (kilépéskor).
  bool _discarded = false;

  /// A szerkeszthető mezők lenyomata (az azonnal mentődő állapot nélkül).
  String _signature() => jsonEncode({
    'title': _title.text.trim(),
    'notes': _notes.deltaJson,
    'urgent': _urgent,
    'recurrence': _recurrence?.toMap(),
    'reminder': _due == null ? null : _reminder?.toMap(),
    'due': _due?.toIso8601String(),
    'time': _due != null && _hasTime,
    'tags': _tags,
    'subtasks': [
      for (final x in _subtasks) [x.id, x.title.trim(), x.isDone],
    ],
    'attachments': [for (final a in _attachments) a.id],
    'type': _type.name,
    'assignee': _assigneeId,
    'release': _releaseId,
    'project': _projectId,
  });

  bool get _dirty => !_discarded && _signature() != _baseline;

  /// Gépelés közben csak akkor építjük újra, ha a mentetlen állapot vált.
  void _onEdit() {
    final dirty = _dirty;
    if (dirty != _wasDirty && mounted) setState(() => _wasDirty = dirty);
  }

  @override
  void initState() {
    super.initState();
    _baseline = _signature();
    _title.addListener(_onEdit);
    _notes.quillController.addListener(_onEdit);
    widget.guard?._confirm = _confirmDiscard;
  }

  /// Mentetlen módosításnál rákérdez; igaz, ha el lehet hagyni az oldalt.
  Future<bool> _confirmDiscard() async {
    if (!_dirty) return true;
    final l10n = context.l10n;
    final ok = await showConfirmDialog(
      context,
      title: l10n.taskUnsavedTitle,
      message: l10n.taskUnsavedMessage,
      confirmLabel: l10n.taskDiscard,
      cancelLabel: l10n.commonCancel,
    );
    if (ok && mounted) setState(() => _discarded = true);
    return ok;
  }

  /// Elvégezve / lezárva / újranyitva: azonnal mentődik.
  void _setDone(bool done, {bool closed = false}) {
    setState(() {
      _isDone = done;
      _closed = done && closed;
    });
    unawaited(
      ref
          .read(tasksRepositoryProvider)
          .setDone(widget.task, done, closed: closed),
    );
  }

  /// Áthelyezés egy munkafolyamat-állapotba (a legördülőből): azonnal
  /// mentődik, mint a táblán.
  void _moveTo(String stateId, String doneStateId) {
    final repo = ref.read(tasksRepositoryProvider);
    final task = widget.task;
    final toDone = stateId == doneStateId;
    setState(() {
      _isDone = toDone;
      _closed = false;
      if (!toDone) _stateId = stateId;
    });
    if (toDone) {
      if (!task.isDone || task.isClosed) unawaited(repo.setDone(task, true));
    } else {
      unawaited(repo.moveToState(task, stateId, isDoneState: false));
    }
  }

  /// Vissza az előző oldalra (vagy a feladat helyére).
  void _leave() => leaveTask(context, widget.task);

  @override
  void dispose() {
    if (widget.guard?._confirm == _confirmDiscard) {
      widget.guard?._confirm = null;
    }
    if (_uploaded.isNotEmpty) _files.deleteAll(_uploaded);
    _title.dispose();
    _notes.dispose();
    _newSubtask.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showAdaptiveDatePicker(
      context,
      initialDate: _due ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10),
    );
    if (picked == null) return;
    setState(() {
      final old = _due;
      _due = _hasTime && old != null
          ? DateTime(
              picked.year,
              picked.month,
              picked.day,
              old.hour,
              old.minute,
            )
          : picked;
    });
  }

  Future<void> _pickTime() async {
    final base = _due ?? DateTime.now();
    // Csak szöveges bevitel, óra számlap nélkül; telefonon alsó panelen.
    final picked = await showAdaptiveTimePicker(
      context,
      initialTime: _hasTime
          ? TimeOfDay.fromDateTime(base)
          : defaultPickerTime(DateTime.now()),
    );
    if (picked == null) return;
    setState(() {
      _due = DateTime(
        base.year,
        base.month,
        base.day,
        picked.hour,
        picked.minute,
      );
      _hasTime = true;
    });
  }

  void _setQuickDate(int daysFromToday) {
    final d = AppDates.startOfDay(DateTime.now())
        .add(Duration(days: daysFromToday));
    setState(() {
      final old = _due;
      _due = _hasTime && old != null
          ? DateTime(d.year, d.month, d.day, old.hour, old.minute)
          : d;
    });
  }

  /// A „Tallózás” gomb: fájlok kiválasztása a gépről.
  Future<void> _attach() async {
    final List<PlatformFile> files;
    try {
      files = await FilePicker.pickFiles(dialogTitle: context.l10n.taskAttach);
    } catch (e) {
      debugPrint('File picker failed: $e');
      if (mounted) {
        setState(() => _attachError = context.l10n.taskAttachPickFailed('$e'));
      }
      return;
    }
    await _addFiles([
      for (final f in files)
        PendingAttachment(
          f.name,
          () async => await f.length() ?? 0,
          f.readAsBytes,
        ),
    ]);
  }

  /// Kiválasztott vagy ráhúzott fájlok ellenőrzése és feltöltése.
  Future<void> _addFiles(List<PendingAttachment> files) async {
    if (!mounted || files.isEmpty) return;
    final l10n = context.l10n;
    setState(() => _attachError = null);
    void say(String m) {
      if (mounted) setState(() => _attachError = m);
    }

    // A csatolmány a projekt tulajdonosának csomagja és kvótája szerint
    // (gyors listán az enyém); a szerver is ellenőrzi.
    final serverProject = widget.task.projectId;
    final limits = ref.read(projectOwnerLimitsProvider(serverProject));
    if (!limits.uploads) {
      await showProRequired(context, l10n.proUploads);
      return;
    }
    final me = ref.read(currentUidProvider) ?? '';
    final project = serverProject.isEmpty
        ? null
        : ref.read(projectProvider(serverProject));
    final ownerId = project?.ownerId ?? me;
    // Csapatprojektnél a csapat közös kvótája fizet (`team:<id>`).
    final team = project?.isTeamProject ?? false
        ? (ref.read(myTeamsProvider).value ?? const <Team>[])
              .where((t) => t.id == project!.teamId)
              .firstOrNull
        : null;
    if (team != null && team.quotaFull) {
      say(l10n.taskAttachQuotaFull);
      return;
    }
    final billTo = project?.isTeamProject ?? false
        ? 'team:${project!.teamId}'
        : ownerId.isEmpty
        ? me
        : ownerId;
    var used = billTo == me
        ? ref.read(subscriptionProvider).value?.storageBytes ?? 0
        : 0;
    final maxMb = (limits.maxFileBytes / (1024 * 1024)).round();
    final room = TaskAttachment.maxPerTask - _attachments.length - _uploading;
    if (files.length > room) say(l10n.taskAttachLimit);
    for (final f in files.take(room < 0 ? 0 : room)) {
      final int size;
      try {
        size = await f.length();
      } catch (_) {
        say(l10n.taskAttachFailed(f.name));
        continue;
      }
      if (size > limits.maxFileBytes) {
        say(l10n.taskAttachTooLarge(f.name, maxMb));
        continue;
      }
      // A saját kvótámat előre látom; a vendégét csak a szerver.
      if (billTo == me && used + size > limits.storageQuotaBytes) {
        say(l10n.taskAttachQuotaFull);
        continue;
      }
      used += size;
      if (!mounted) return;
      setState(() => _uploading++);
      try {
        final a = await _files.upload(
          taskId: _taskId,
          name: f.name,
          bytes: await f.read(),
          billTo: billTo,
          maxBytes: limits.maxFileBytes,
        );
        _uploaded.add(a);
        if (mounted) setState(() => _attachments = [..._attachments, a]);
      } on AttachmentTooLarge {
        say(l10n.taskAttachTooLarge(f.name, maxMb));
      } on AttachmentNotAllowed {
        say(l10n.taskAttachNotAllowed);
      } catch (e) {
        debugPrint('Attachment upload failed: $e');
        say(l10n.taskAttachFailed(f.name));
      } finally {
        if (mounted) setState(() => _uploading--);
      }
    }
  }

  Future<void> _openAttachment(TaskAttachment a) async {
    final failed = context.l10n.taskAttachOpenFailed;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await openExternalLink(await _files.downloadUrl(a));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(failed), persist: false));
    }
  }

  void _removeAttachment(TaskAttachment a) => setState(() {
    _attachments = _attachments.where((x) => x.id != a.id).toList();
    _removed.add(a);
  });

  void _addSubtask() {
    final text = _newSubtask.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _subtasks = [
        ..._subtasks,
        Subtask(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          title: text,
        ),
      ];
      _newSubtask.clear();
    });
  }

  /// Egy másik változat átvétele a szerkesztőbe (ütközés után, a [groups]
  /// részekre).
  void _adopt(TodoTask t, Set<String> groups) {
    for (final g in groups) {
      switch (g) {
        case TaskSync.title:
          _title.text = t.title;
        case TaskSync.notes:
          _notes.replace(deltaJson: t.notesDelta, plainText: t.notes);
        case TaskSync.status:
          _isDone = t.isDone;
          _closed = t.isClosed;
          _stateId = t.stateId;
        case TaskSync.urgent:
          _urgent = t.isUrgent;
        case TaskSync.type:
          _type = t.type;
        case TaskSync.assignee:
          _assigneeId = t.assigneeId;
        case TaskSync.schedule:
          _due = t.dueDate;
          _hasTime = t.hasDueTime;
          _recurrence = t.recurrence;
          _reminder = t.reminder;
        case TaskSync.tags:
          _tags = [...t.tags];
        case TaskSync.subtasks:
          _subtasks = [...t.subtasks];
        case TaskSync.attachments:
          _attachments = [...t.attachments];
        case TaskSync.release:
          _releaseId = t.releaseId;
      }
    }
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      // Hiba a mezőnél (piros keret és szöveg), nem a lap mögötti értesítés.
      setState(() => _titleError = true);
      return;
    }
    if (_uploading > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.taskAttachWait), persist: false),
      );
      return;
    }
    final repo = ref.read(tasksRepositoryProvider);
    final tags = ref.read(tagsRepositoryProvider);
    final knownTags = {
      for (final t in ref.read(tagsProvider).value ?? const <Tag>[]) t.id,
    };
    // Ütemezett feladatnak kell határidő: alapból ma.
    if (_recurrence != null && _due == null) {
      final now = DateTime.now();
      _due = DateTime(now.year, now.month, now.day);
      _hasTime = false;
    }
    final projectId = _projectId;
    final wasDone = widget.task.isDone;
    final draft = widget.task.copyWith(
      projectId: projectId,
      // Gyors listán nincs típus és állapot.
      type: projectId.isEmpty ? TaskType.task : _type,
      stateId: () => projectId.isEmpty ? null : _stateId,
      title: title,
      notes: _notes.plainText,
      notesDelta: () => _notes.deltaJson,
      isDone: _isDone,
      isClosed: _closed,
      isUrgent: _urgent,
      recurrence: () => _recurrence,
      reminder: () => _due == null ? null : _reminder,
      dueDate: () => _due,
      hasDueTime: _due != null && _hasTime,
      tags: _tags,
      attachments: _attachments,
      // Release csak ugyanabban a projektben (áthelyezéskor elvész).
      releaseId: () => projectId.isEmpty || projectId != widget.task.projectId
          ? null
          : _releaseId,
      // Csak a (cél)projekt tagja lehet felelős.
      assigneeId: () {
        final members = ref.read(projectProvider(projectId))?.members;
        final a = _assigneeId;
        return projectId.isEmpty ||
                a == null ||
                !(members?.contains(a) ?? false)
            ? null
            : a;
      },
      subtasks: [
        for (final x in _subtasks)
          if (x.title.trim().isNotEmpty) x.copyWith(title: x.title.trim()),
      ],
    );

    // Ha amióta megnyitottuk, más is módosította ugyanazokat a részeket
    // (a helyi adatok szerint), megkérdezzük, melyik maradjon.
    var toSave = draft;
    final (clash, current) = await repo.conflictsBeforeSave(draft, _saveBase);
    if (!mounted) return;
    if (clash.isNotEmpty && current != null) {
      final keepMine = await showSaveConflictSheet(
        context,
        current: current,
        mine: draft,
        groups: clash,
      );
      if (keepMine == null || !mounted) return;
      if (!keepMine) {
        final theirs = TaskSync.groups(current);
        for (final g in clash) {
          toSave = TaskSync.apply(
            toSave,
            g,
            FieldSync.decode(FieldSync.encode(theirs[g])),
          );
        }
        _adopt(toSave, clash);
      }
    }

    // Írás a helyi cache-be azonnal; a szinkron a háttérben fut.
    unawaited(repo.save(toSave, previous: _saveBase));
    if (toSave.isDone != wasDone) {
      unawaited(repo.setDone(toSave, toSave.isDone, closed: toSave.isClosed));
    }
    _saveBase = toSave;
    unawaited(tags.ensure(toSave.tags, known: knownTags));
    _uploaded.clear();
    _files.deleteAll([..._removed]);
    _removed.clear();
    setState(() {
      _baseline = _signature();
      _wasDirty = false;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(context.l10n.taskSaved), persist: false),
      );
  }

  Future<void> _delete() async {
    final ok = await showConfirmDialog(
      context,
      title: context.l10n.taskDeleteTitle,
      message: context.l10n.taskDeleteMessage,
    );
    if (!ok || !mounted) return;
    unawaited(
      ref
          .read(tasksRepositoryProvider)
          .delete(widget.task.id, task: widget.task),
    );
    _uploaded.clear();
    _files.deleteAll([..._attachments, ..._removed]);
    setState(() => _discarded = true);
    _leave();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final savedTags = ref.watch(tagsProvider).value ?? const <Tag>[];
    final done = _subtasks.where((s) => s.isDone).length;
    final l10n = context.l10n;
    // A projekt munkafolyamat-állapotai (gyors listán nincs).
    final attachLimits = ref.watch(
      projectOwnerLimitsProvider(widget.task.projectId),
    );
    final project = _projectId.isEmpty
        ? null
        : ref.watch(projectProvider(_projectId));
    final me = ref.watch(currentUidProvider);
    // A lehetséges felelősök: a projekt tagjai (én elöl).
    final assignees = [
      if (me != null && (project?.members.contains(me) ?? false)) me,
      for (final m in otherMembers(project, me)) m.uid,
    ];
    // A projekt release-ei (csak fizetős projektben választható).
    final releases =
        _projectId.isNotEmpty &&
            _projectId == widget.task.projectId &&
            ref.watch(releasesEnabledProvider(_projectId))
        ? (ref.watch(projectReleasesProvider(_projectId)).value ??
              const <Release>[])
        : const <Release>[];
    final states = _projectId.isEmpty
        ? null
        : ref.watch(projectProvider(_projectId))?.states;
    final currentState = states == null
        ? null
        : ProjectStates.effectiveId(
            TodoTask(
              id: '',
              projectId: '',
              title: '',
              isDone: _isDone,
              stateId: _stateId,
            ),
            states,
          );
    final errorBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppTheme.controlRadius),
      borderSide: BorderSide(color: scheme.error, width: 1.5),
    );

    final main = <Widget>[
      TextField(
        key: const Key('taskTitleField'),
        controller: _title,

        textCapitalization: TextCapitalization.sentences,
        onChanged: (_) {
          if (_titleError) setState(() => _titleError = false);
        },
        decoration: InputDecoration(
          hintText: l10n.taskTitleHint,
          errorText: _titleError ? l10n.taskTitleRequired : null,
          errorBorder: errorBorder,
          focusedErrorBorder: errorBorder,
        ),
        style: AppTheme.taskFieldStyle(context),
      ),
      const SizedBox(height: 12),
      NotesEditor(controller: _notes),
      _Section(
        title: _subtasks.isEmpty
            ? l10n.taskSubtasks
            : l10n.taskSubtasksProgress(
                done,
                _subtasks.length,
                (done / _subtasks.length * 100).round(),
              ),
      ),
      for (final s in _subtasks)
        Row(
          children: [
            Checkbox(
              value: s.isDone,
              onChanged: (v) => setState(() {
                _subtasks = [
                  for (final x in _subtasks)
                    x.id == s.id ? x.copyWith(isDone: v ?? false) : x,
                ];
              }),
            ),
            // A részfeladat címe helyben szerkeszthető.
            Expanded(
              child: _SubtaskTitleField(
                key: ValueKey('subtaskTitle-${s.id}'),
                initial: s.title,
                done: s.isDone,
                onChanged: (v) {
                  _subtasks = [
                    for (final x in _subtasks)
                      x.id == s.id ? x.copyWith(title: v) : x,
                  ];
                  _onEdit();
                },
              ),
            ),
            IconButton(
              tooltip: l10n.commonRemove,
              icon: const Icon(Icons.close, size: 18),
              onPressed: () => setState(() {
                _subtasks = _subtasks.where((x) => x.id != s.id).toList();
              }),
            ),
          ],
        ),
      TextField(
        controller: _newSubtask,
        textCapitalization: TextCapitalization.sentences,
        style: AppTheme.taskFieldStyle(context),
        decoration: InputDecoration(
          hintText: l10n.taskNewSubtask,
          prefixIcon: const Icon(Icons.add),
          suffixIcon: IconButton(
            icon: const Icon(Icons.keyboard_return),
            onPressed: _addSubtask,
          ),
        ),
        onSubmitted: (_) => _addSubtask(),
      ),
      _Section(
        title: _attachments.isEmpty
            ? l10n.taskAttachments
            : '${l10n.taskAttachments} (${_attachments.length})',
      ),
      AttachmentsSection(
        allowed: attachLimits.uploads,
        maxFileBytes: attachLimits.maxFileBytes,
        onLocked: () => unawaited(showProRequired(context, l10n.proUploads)),
        attachments: _attachments,
        uploading: _uploading,
        error: _attachError,
        onAdd: () => unawaited(_attach()),
        onDrop: (files) => unawaited(_addFiles(files)),
        onOpen: (a) => unawaited(_openAttachment(a)),
        onRemove: _removeAttachment,
      ),
    ];
    // Megjegyzések és tevékenységek (csak projekt feladaton); lezárt
    // feladatnál is írható.
    final discussion =
        widget.task.projectId.isNotEmpty && _projectId == widget.task.projectId
        ? _Discussion(task: widget.task)
        : null;
    // Ráfordított idő: azonnal mentődik, kész feladatra is rögzíthető.
    final timeSection = TaskTimeSection(taskId: widget.task.id);
    // Kész vagy lezárt feladat csak újranyitás után módosítható.
    Widget lockable(Widget child) => _isDone
        ? AbsorbPointer(
            key: const Key('taskLocked'),
            child: Opacity(opacity: 0.55, child: child),
          )
        : child;
    final deleteButton = Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        key: const Key('taskDelete'),
        style: TextButton.styleFrom(foregroundColor: scheme.error),
        onPressed: _delete,
        icon: const Icon(Icons.delete_outline),
        label: Text(l10n.taskDeleteTitle),
      ),
    );
    final side = <Widget>[
      const SizedBox(height: 16),
      // Csak maga a kapcsoló kattintható, a sor nem.
      Row(
        children: [
          Icon(
            _urgent ? Icons.flag_rounded : Icons.outlined_flag_rounded,
            color: _urgent ? AppColors.urgent : null,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.taskUrgent,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontSize: AppFontSizes.taskEditorOptionTitle,
                  ),
                ),
                Text(
                  l10n.taskUrgentHint,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: AppFontSizes.taskEditorOptionHint,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            key: const Key('urgentSwitch'),
            value: _urgent,
            onChanged: (v) => setState(() => _urgent = v),
          ),
        ],
      ),
      // Típus csak projekt feladatnál (a gyors listán nincs).
      if (_projectId.isNotEmpty) ...[
        _Section(title: l10n.taskType),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final t in TaskType.values)
              ChoiceChip(
                key: Key('taskType-${t.name}'),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                avatar: Icon(
                  taskTypeIcon(t),
                  size: 16,
                  color: _type == t
                      ? AppTheme.chipForeground(context, true)
                      : taskTypeColor(t, scheme),
                ),
                label: Text(taskTypeLabel(t, l10n)),
                labelStyle: TextStyle(
                  color: AppTheme.chipForeground(context, _type == t),
                ),
                showCheckmark: false,
                selected: _type == t,
                onSelected: (_) => setState(() => _type = t),
              ),
          ],
        ),
      ],
      if (assignees.length > 1) ...[
        _Section(title: l10n.taskAssignee),
        // Egyszerre egy felelős: legördülő (mobilon alsó lap).
        AdaptiveDropdown<String>(
          key: ValueKey('taskAssignee-$_assigneeId'),
          fieldKey: const Key('taskAssignee'),
          value: _assigneeId ?? '',
          sheetTitle: l10n.taskAssignee,
          items: [
            DropdownMenuItem(value: '', child: Text(l10n.taskAssigneeNone)),
            for (final uid in assignees)
              DropdownMenuItem(
                value: uid,
                child: Row(
                  children: [
                    MemberAvatar(
                      label:
                          project?.memberInfo[uid]?.label ??
                          memberLabel(l10n, project, uid, me: me),
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        memberLabel(l10n, project, uid, me: me),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          onChanged: (v) =>
              setState(() => _assigneeId = (v == null || v.isEmpty) ? null : v),
        ),
        if (me != null && _assigneeId != me) ...[
          const SizedBox(height: 6),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              key: const Key('taskAssignToMe'),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                minimumSize: const Size(0, 36),
              ),
              onPressed: () => setState(() => _assigneeId = me),
              child: Text(l10n.taskAssignToMe),
            ),
          ),
        ],
      ],
      if (releases.isNotEmpty || _releaseId != null) ...[
        _Section(title: l10n.taskRelease),
        AdaptiveDropdown<String>(
          key: ValueKey('taskRelease-$_releaseId'),
          fieldKey: const Key('taskRelease'),
          value: _releaseId ?? '',
          sheetTitle: l10n.taskRelease,
          items: [
            DropdownMenuItem(value: '', child: Text(l10n.releaseBacklog)),
            for (final r in releases)
              DropdownMenuItem(
                value: r.id,
                child: Text(r.name, overflow: TextOverflow.ellipsis),
              ),
            // Törölt / nem látható release: maradjon kiválasztható érték.
            if (_releaseId != null && !releases.any((r) => r.id == _releaseId))
              DropdownMenuItem(
                value: _releaseId!,
                child: Text(l10n.releaseUnknown),
              ),
          ],
          onChanged: (v) =>
              setState(() => _releaseId = (v == null || v.isEmpty) ? null : v),
        ),
      ],
      _Section(title: l10n.taskDue),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          // Ha van dátum, csak az látszik; törlés után visszajönnek
          // a gyors gombok.
          if (_due == null) ...[
            ActionChip(
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              label: Text(l10n.taskToday),
              onPressed: () => _setQuickDate(0),
            ),
            ActionChip(
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              label: Text(l10n.taskTomorrow),
              onPressed: () => _setQuickDate(1),
            ),
          ],
          InputChip(
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            key: const Key('dueDateChip'),
            avatar: Icon(
              Icons.event_outlined,
              size: 18,
              color: AppTheme.chipForeground(context, _due != null),
            ),
            labelStyle: TextStyle(
              color: AppTheme.chipForeground(context, _due != null),
            ),
            deleteIconColor: AppTheme.chipForeground(context, _due != null),
            label: Text(
              _due == null ? l10n.taskDate : AppDates.friendly(_due!, l10n),
            ),
            selected: _due != null,
            showCheckmark: false,
            onPressed: _pickDate,
            onDeleted: _due == null
                ? null
                : () => setState(() {
                    _due = null;
                    _hasTime = false;
                  }),
          ),
          InputChip(
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            avatar: Icon(
              Icons.schedule,
              size: 18,
              color: AppTheme.chipForeground(context, _hasTime && _due != null),
            ),
            labelStyle: TextStyle(
              color: AppTheme.chipForeground(context, _hasTime && _due != null),
            ),
            deleteIconColor: AppTheme.chipForeground(
              context,
              _hasTime && _due != null,
            ),
            label: Text(
              _hasTime && _due != null
                  ? TimeOfDay.fromDateTime(_due!).format(context)
                  : l10n.taskTime,
            ),
            selected: _hasTime && _due != null,
            showCheckmark: false,
            onPressed: _pickTime,
            onDeleted: _hasTime
                ? () => setState(() {
                    _hasTime = false;
                    final d = _due;
                    if (d != null) _due = AppDates.startOfDay(d);
                  })
                : null,
          ),
          ReminderPicker(
            value: _reminder,
            enabled: _due != null,
            onChanged: (r) => setState(() => _reminder = r),
          ),
        ],
      ),
      _Section(title: l10n.taskRecurrence),
      RecurrencePicker(
        value: _recurrence,
        startWeekday: _due?.weekday,
        onChanged: (r) => setState(() => _recurrence = r),
      ),
      _Section(title: l10n.taskTags),
      TagInput(
        selected: _tags,
        saved: savedTags.map((t) => t.name).toList(),
        onChanged: (tags) => setState(() => _tags = tags),
      ),
      // Projekthez rendelt feladat nem helyezhető át; a gyors listáról
      // projektbe tehető.
      if (widget.task.projectId.isEmpty) ...[
        _Section(title: l10n.taskLocation),
        TaskLocationPicker(
          value: _projectId,
          onChanged: (v) => setState(() => _projectId = v),
        ),
      ],
    ];

    final saveButton = FilledButton(
      key: const Key('taskSave'),
      // Csak módosítás után aktív.
      onPressed: _dirty ? _save : null,
      child: Text(l10n.commonSave),
    );
    // Állapot (munkafolyamat) legördülőből; azonnal mentődik.
    final stateSelector = states == null || currentState == null
        ? null
        : Builder(
            builder: (context) => AdaptiveDropdown<String>(
              key: ValueKey('taskState-$currentState'),
              fieldKey: const Key('taskState'),
              value: currentState,
              sheetTitle: l10n.taskState,
              // Pontosan [taskStatusBarHeight] magas, mint mellette a
              // gombok (a sűrűség platformtól függetlenül rögzített).
              decoration: const InputDecoration(
                isDense: true,
                visualDensity: VisualDensity.standard,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
              items: [
                for (final st in states)
                  DropdownMenuItem(
                    value: st.id,
                    child: Text(
                      stateLabel(st, l10n),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (id) {
                if (id != null) _moveTo(id, states.last.id);
              },
            ),
          );

    // A választók, kapcsolók koppintására a fókusz nem marad (és nem tér
    // vissza) a szövegmezőkben, így a billentyűzet sem ugrik fel.
    final dirty = _dirty;
    return PopScope(
      // Mentetlen módosításnál (pl. rendszer vissza gomb) rákérdez.
      canPop: !dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmDiscard() && mounted) _leave();
      },
      child: TapOutsideUnfocus(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Két oszlop csak ott, ahol a középső rész sem szűkül össze
            // (tableten egy oszlop).
            final twoColumns = constraints.maxWidth >= 960;
            final pad = Breakpoints.isWide(context) ? 24.0 : 16.0;
            final status = _TaskStatusBar(
              // Kész vagy lezárt feladatnál nincs állapotválasztó.
              state: _isDone ? null : stateSelector,
              done: _isDone,
              closed: _closed,
              onComplete: () => _setDone(true),
              onClose: () => _setDone(true, closed: true),
              onReopen: () => _setDone(false),
              trailing: twoColumns && !_isDone
                  ? FilledButton(
                      key: const Key('taskSave'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(96, taskStatusBarHeight),
                        maximumSize: const Size.fromHeight(taskStatusBarHeight),
                        visualDensity: VisualDensity.standard,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: _dirty ? _save : null,
                      child: Text(l10n.commonSave),
                    )
                  : null,
            );
            final sidePanel = Container(
              key: const Key('taskProperties'),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [...side, const SizedBox(height: 16), deleteButton],
              ),
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    key: const Key('taskEditorList'),
                    padding: EdgeInsets.fromLTRB(pad, 12, pad, 32),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1180),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            status,
                            const SizedBox(height: 16),
                            if (twoColumns)
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        lockable(
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: main,
                                          ),
                                        ),
                                        timeSection,
                                        ?discussion,
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 32),
                                  // Tulajdonságok oldalsávja.
                                  SizedBox(
                                    width: 340,
                                    child: lockable(sidePanel),
                                  ),
                                ],
                              )
                            else ...[
                              lockable(
                                Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    ...main.take(3),
                                    ...side,
                                    ...main.skip(3),
                                    // Nyitott feladatnál a törlés gomb
                                    // fölött (kész feladatnál alább, mert
                                    // arra is rögzíthető idő).
                                    if (!_isDone) timeSection,
                                    const SizedBox(height: 24),
                                    deleteButton,
                                  ],
                                ),
                              ),
                              if (_isDone) timeSection,
                              ?discussion,
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (!twoColumns && !_isDone)
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        pad,
                        8,
                        pad,
                        8 + MediaQuery.viewInsetsOf(context).bottom,
                      ),
                      child: SizedBox(
                        height: AppTheme.buttonHeight,
                        child: saveButton,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Az adatlap állapotsorának magassága: ennyi minden gomb és a legördülő.
const taskStatusBarHeight = 40.0;

/// Vízszintesen tömör, függőlegesen rögzített sűrűség (a magasságot a
/// [taskStatusBarHeight] adja, platformtól függetlenül).
const _statusDensity = VisualDensity(horizontal: -2, vertical: 0);

/// Állapotsor az adatlap tetején: nyitott feladatnál „Elvégezve” és
/// „Lezárás” (nem releváns), lezárt / kész feladatnál az állapot és
/// „Újranyitás”.
class _TaskStatusBar extends StatelessWidget {
  const _TaskStatusBar({
    this.state,
    required this.done,
    required this.closed,
    required this.onComplete,
    required this.onClose,
    required this.onReopen,
    this.trailing,
  });

  /// Az állapot legördülő (projekt feladatnál).
  final Widget? state;
  final bool done;
  final bool closed;
  final VoidCallback onComplete;
  final VoidCallback onClose;
  final VoidCallback onReopen;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    // Minden elem (állapot legördülő, Elvégezve, Lezárás, címke,
    // Újranyitás, Mentés) egyformán [taskStatusBarHeight] magas, nyitott és
    // kész / lezárt feladatnál is.
    final compact = OutlinedButton.styleFrom(
      minimumSize: const Size(0, taskStatusBarHeight),
      maximumSize: const Size.fromHeight(taskStatusBarHeight),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: _statusDensity,
    );
    final actions = <Widget>[
      if (!done) ...[
        OutlinedButton.icon(
          key: const Key('taskComplete'),
          style: compact,
          onPressed: onComplete,
          icon: const Icon(
            Icons.check_circle_outline,
            color: AppColors.success,
          ),
          label: Text(l10n.taskDone, overflow: TextOverflow.ellipsis),
        ),
        Tooltip(
          message: l10n.taskCloseHint,
          child: OutlinedButton.icon(
            key: const Key('taskClose'),
            style: compact,
            onPressed: onClose,
            icon: Icon(Icons.block, color: scheme.onSurfaceVariant),
            label: Text(l10n.taskClose, overflow: TextOverflow.ellipsis),
          ),
        ),
      ] else ...[
        // Címke: a sor magasságát kitöltve, akkora, mint az Újranyitás.
        DecoratedBox(
          key: const Key('taskStatusChip'),
          decoration: BoxDecoration(
            color: closed
                ? scheme.surfaceContainerHighest
                : AppColors.success.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(AppTheme.controlRadius),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  closed ? Icons.block : Icons.check_circle,
                  size: 18,
                  color: closed ? scheme.onSurfaceVariant : AppColors.success,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    closed ? l10n.taskClosed : l10n.taskDone,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontSize: AppFontSizes.taskEditorStatusLabel,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
        TextButton.icon(
          key: const Key('taskReopen'),
          style: TextButton.styleFrom(
            minimumSize: const Size(0, taskStatusBarHeight),
            maximumSize: const Size.fromHeight(taskStatusBarHeight),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: _statusDensity,
          ),
          onPressed: onReopen,
          icon: const Icon(Icons.replay),
          label: Text(l10n.taskReopen, overflow: TextOverflow.ellipsis),
        ),
      ],
    ];
    Widget row(List<Widget> children) => SizedBox(
      height: taskStatusBarHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: children,
      ),
    );
    final wide = trailing != null;
    if (wide || state == null) {
      return row([
        if (state case final st?) SizedBox(width: 220, child: st),
        // A gombok balra; keskeny kijelzőn összehúzódhatnak (a felirat
        // rövidül). A maradék hely utánuk van, így a Mentés a jobb szélen.
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [for (final a in actions) Flexible(child: a)],
          ),
        ),
        ?trailing,
      ]);
    }
    // Keskenyen: az állapot teljes szélességben, alatta a gombok.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        state!,
        const SizedBox(height: 8),
        row([for (final a in actions) Expanded(child: a)]),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 8),
    child: Text(
      title,
      style: Theme.of(context).textTheme.labelLarge
          ?.copyWith(fontSize: AppFontSizes.taskEditorSectionTitle),
    ),
  );
}

/// Megjegyzések vagy tevékenységek ugyanazon a helyen; a cím melletti
/// gombbal lehet oda-vissza váltani.
class _Discussion extends StatefulWidget {
  const _Discussion({required this.task});

  final TodoTask task;

  @override
  State<_Discussion> createState() => _DiscussionState();
}

class _DiscussionState extends State<_Discussion> {
  bool _activity = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    Widget tab(String label, bool selected, VoidCallback onTap, Key key) =>
        TextButton(
          key: key,
          style: TextButton.styleFrom(
            minimumSize: const Size(0, 32),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            backgroundColor: selected
                ? scheme.primary.withValues(alpha: 0.1)
                : null,
            foregroundColor: selected
                ? scheme.primary
                : scheme.onSurfaceVariant,
          ),
          onPressed: selected ? null : onTap,
          child: Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              fontSize: AppFontSizes.taskEditorTabLabel,
              color: selected ? scheme.primary : scheme.onSurfaceVariant,
            ),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 8),
          // Keskeny képernyőn (vagy nagy betűmérettel) a második fül új
          // sorba kerül, nem lóg ki.
          child: Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              tab(
                l10n.taskComments,
                !_activity,
                () => setState(() => _activity = false),
                const Key('discussionComments'),
              ),
              tab(
                l10n.activityTitle,
                _activity,
                () => setState(() => _activity = true),
                const Key('discussionActivity'),
              ),
            ],
          ),
        ),
        if (_activity)
          TaskActivity(task: widget.task)
        else
          TaskComments(task: widget.task),
      ],
    );
  }
}

/// Részfeladat címe szerkeszthető mezőként; kipipálva áthúzva.
class _SubtaskTitleField extends StatefulWidget {
  const _SubtaskTitleField({
    super.key,
    required this.initial,
    required this.done,
    required this.onChanged,
  });

  final String initial;
  final bool done;
  final ValueChanged<String> onChanged;

  @override
  State<_SubtaskTitleField> createState() => _SubtaskTitleFieldState();
}

class _SubtaskTitleFieldState extends State<_SubtaskTitleField> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return TextField(
      controller: _controller,
      textCapitalization: TextCapitalization.sentences,
      onChanged: widget.onChanged,
      style: AppTheme.taskFieldStyle(context)?.copyWith(
        decoration: widget.done ? TextDecoration.lineThrough : null,
        color: widget.done ? scheme.onSurfaceVariant : null,
      ),
      decoration: const InputDecoration(
        isDense: true,
        filled: false,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        contentPadding: EdgeInsets.symmetric(vertical: 8),
      ),
    );
  }
}

/// Időpont nélküli határidőnél ezt kínálja fel az időválasztó: a mostani
/// idő 5 percre felkerekítve (pl. 13:33 → 13:35, 13:35 → 13:35).
TimeOfDay defaultPickerTime(DateTime now) {
  final minutes = now.hour * 60 + now.minute;
  final rounded = ((minutes + 4) ~/ 5) * 5 % (24 * 60);
  return TimeOfDay(hour: rounded ~/ 60, minute: rounded % 60);
}
