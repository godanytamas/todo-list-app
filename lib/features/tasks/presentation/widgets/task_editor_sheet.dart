import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter/services.dart' show SystemNavigator;
import 'package:file_picker/file_picker.dart';
import 'package:go_router/go_router.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/adaptive_pickers.dart';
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

/// Feladat létrehozása / szerkesztése.
Future<void> showTaskEditor(
  BuildContext context, {
  required String projectId,
  TodoTask? initial,
  String initialTitle = '',
  void Function(TodoTask task, bool done)? onDoneChanged,
}) async {
  // Weben a megnyitott feladatnak saját URL-je van (`/task/:id`), amíg a
  // szerkesztő nyitva van; bezáráskor visszaáll az oldal címe.
  final back = kIsWeb && initial != null
      ? GoRouter.maybeOf(context)?.routerDelegate.currentConfiguration.uri
      : null;
  if (back != null) {
    SystemNavigator.routeInformationUpdated(
      uri: Uri(path: '/task/${initial!.id}'),
      replace: true,
    );
  }
  await showAdaptiveSheet<void>(
    context,
    builder: (_) => TaskEditorSheet(
      projectId: projectId,
      initial: initial,
      initialTitle: initialTitle,
      onDoneChanged: onDoneChanged,
    ),
  );
  if (back != null && !back.path.startsWith('/task/')) {
    SystemNavigator.routeInformationUpdated(uri: back, replace: true);
  }
}

class TaskEditorSheet extends ConsumerStatefulWidget {
  const TaskEditorSheet({
    super.key,
    required this.projectId,
    this.initial,
    this.initialTitle = '',
    this.onDoneChanged,
  });

  final String projectId;
  final TodoTask? initial;
  final String initialTitle;
  final void Function(TodoTask task, bool done)? onDoneChanged;

  @override
  ConsumerState<TaskEditorSheet> createState() => _TaskEditorSheetState();
}

class _TaskEditorSheetState extends ConsumerState<TaskEditorSheet> {
  late final _title = TextEditingController(
    text: widget.initial?.title ?? widget.initialTitle,
  );
  late final _notes = NotesController(
    deltaJson: widget.initial?.notesDelta,
    plainText: widget.initial?.notes ?? '',
  );

  /// A feladat helye: projekt azonosító (üres: gyors lista).
  late String _projectId = widget.initial?.projectId ?? widget.projectId;
  final _newSubtask = TextEditingController();

  late bool _urgent = widget.initial?.isUrgent ?? false;
  late Recurrence? _recurrence = widget.initial?.recurrence;
  late Reminder? _reminder = widget.initial?.reminder;
  late DateTime? _due = widget.initial?.dueDate;
  late bool _hasTime = widget.initial?.hasDueTime ?? false;
  late List<String> _tags = [...?widget.initial?.tags];
  late List<Subtask> _subtasks = [...?widget.initial?.subtasks];

  /// A feladat azonosítója (új feladatnál előre, a csatolmányok helyéhez).
  late final String _taskId =
      widget.initial?.id ?? ref.read(tasksRepositoryProvider).newId();
  late List<TaskAttachment> _attachments = [...?widget.initial?.attachments];

  /// Ebben a szerkesztésben feltöltött, illetve eltávolított fájlok: mentés
  /// nélkül bezárva a feltöltöttek törlődnek, mentéskor az eltávolítottak.
  final _uploaded = <TaskAttachment>[];
  final _removed = <TaskAttachment>[];
  int _uploading = 0;
  String? _attachError;
  bool _saved = false;
  late final AttachmentActions _files = ref.read(attachmentActionsProvider);
  late bool _isDone = widget.initial?.isDone ?? false;
  late TaskType _type = widget.initial?.type ?? TaskType.task;

  /// A választott köztes állapot (a kész állapotot az [_isDone] jelzi).
  late String? _stateId = widget.initial?.stateId;
  bool _titleError = false;

  bool get _isNew => widget.initial == null;

  @override
  void dispose() {
    if (!_saved && _uploaded.isNotEmpty) _files.deleteAll(_uploaded);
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
      if (size > TaskAttachment.maxBytes) {
        say(l10n.taskAttachTooLarge(f.name));
        continue;
      }
      if (!mounted) return;
      setState(() => _uploading++);
      try {
        final a = await _files.upload(
          taskId: _taskId,
          name: f.name,
          bytes: await f.read(),
        );
        _uploaded.add(a);
        if (mounted) setState(() => _attachments = [..._attachments, a]);
      } on AttachmentTooLarge {
        say(l10n.taskAttachTooLarge(f.name));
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

  void _save() {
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
    final isNew = _isNew;
    final wasDone = widget.initial?.isDone ?? false;
    final onDoneChanged = widget.onDoneChanged;
    final base =
        widget.initial ??
        TodoTask(id: _taskId, projectId: widget.projectId, title: title);
    final draft = base.copyWith(
      projectId: projectId,
      // Gyors listán nincs típus és állapot.
      type: projectId.isEmpty ? TaskType.task : _type,
      stateId: () => projectId.isEmpty ? null : _stateId,
      title: title,
      notes: _notes.plainText,
      notesDelta: () => _notes.deltaJson,
      isDone: _isDone,
      isUrgent: _urgent,
      recurrence: () => _recurrence,
      reminder: () => _due == null ? null : _reminder,
      dueDate: () => _due,
      hasDueTime: _due != null && _hasTime,
      tags: _tags,
      attachments: _attachments,
      subtasks: [
        for (final x in _subtasks)
          if (x.title.trim().isNotEmpty) x.copyWith(title: x.title.trim()),
      ],
    );

    // Írás a helyi cache-be azonnal; a szinkron a háttérben fut.
    unawaited(repo.save(draft, isNew: isNew));
    if (draft.isDone != wasDone) {
      onDoneChanged?.call(draft, draft.isDone);
      unawaited(repo.setDone(draft, draft.isDone));
    }
    unawaited(tags.ensure(draft.tags, known: knownTags));
    _saved = true;
    _files.deleteAll(_removed);
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await showConfirmDialog(
      context,
      title: context.l10n.taskDeleteTitle,
      message: context.l10n.taskDeleteMessage,
    );
    if (!ok || !mounted) return;
    unawaited(ref.read(tasksRepositoryProvider).delete(widget.initial!.id));
    _saved = true;
    _files.deleteAll([..._attachments, ..._removed]);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final savedTags = ref.watch(tagsProvider).value ?? const <Tag>[];
    final done = _subtasks.where((s) => s.isDone).length;
    final l10n = context.l10n;
    // A projekt munkafolyamat-állapotai (gyors listán nincs).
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

    // A választók, kapcsolók koppintására a fókusz nem marad (és nem tér
    // vissza) a szövegmezőkben, így a billentyűzet sem ugrik fel.
    return TapOutsideUnfocus(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _isNew ? l10n.taskNew : l10n.taskEdit,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  if (!_isNew)
                    TextButton.icon(
                      key: const Key('taskDoneToggle'),
                      onPressed: () => setState(() => _isDone = !_isDone),
                      icon: Icon(
                        _isDone
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        color: _isDone ? AppColors.success : null,
                      ),
                      label: Text(l10n.taskDone),
                    ),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                key: const Key('taskEditorList'),
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                children: [
                  TextField(
                    key: const Key('taskTitleField'),
                    controller: _title,
                    autofocus: _isNew,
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
                                x.id == s.id
                                    ? x.copyWith(isDone: v ?? false)
                                    : x,
                            ];
                          }),
                        ),
                        // A részfeladat címe helyben szerkeszthető.
                        Expanded(
                          child: _SubtaskTitleField(
                            key: ValueKey('subtaskTitle-${s.id}'),
                            initial: s.title,
                            done: s.isDone,
                            onChanged: (v) => _subtasks = [
                              for (final x in _subtasks)
                                x.id == s.id ? x.copyWith(title: v) : x,
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: l10n.commonRemove,
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () => setState(() {
                            _subtasks = _subtasks
                                .where((x) => x.id != s.id)
                                .toList();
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
                  const SizedBox(height: 16),
                  // Csak maga a kapcsoló kattintható, a sor nem.
                  Row(
                    children: [
                      Icon(
                        _urgent
                            ? Icons.flag_rounded
                            : Icons.outlined_flag_rounded,
                        color: _urgent ? AppColors.urgent : null,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.taskUrgent,
                              style: theme.textTheme.bodyLarge,
                            ),
                            Text(
                              l10n.taskUrgentHint,
                              style: theme.textTheme.bodyMedium?.copyWith(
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
                  _Section(title: l10n.taskDue),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      // Ha van dátum, csak az látszik; törlés után visszajönnek
                      // a gyors gombok.
                      if (_due == null) ...[
                        ActionChip(
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          label: Text(l10n.taskToday),
                          onPressed: () => _setQuickDate(0),
                        ),
                        ActionChip(
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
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
                        deleteIconColor: AppTheme.chipForeground(
                          context,
                          _due != null,
                        ),
                        label: Text(
                          _due == null
                              ? l10n.taskDate
                              : AppDates.friendly(_due!, l10n),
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
                          color: AppTheme.chipForeground(
                            context,
                            _hasTime && _due != null,
                          ),
                        ),
                        labelStyle: TextStyle(
                          color: AppTheme.chipForeground(
                            context,
                            _hasTime && _due != null,
                          ),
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
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            avatar: Icon(
                              taskTypeIcon(t),
                              size: 16,
                              color: _type == t
                                  ? AppTheme.chipForeground(context, true)
                                  : taskTypeColor(t, scheme),
                            ),
                            label: Text(taskTypeLabel(t, l10n)),
                            labelStyle: TextStyle(
                              color: AppTheme.chipForeground(
                                context,
                                _type == t,
                              ),
                            ),
                            showCheckmark: false,
                            selected: _type == t,
                            onSelected: (_) => setState(() => _type = t),
                          ),
                      ],
                    ),
                  ],
                  if (states != null) ...[
                    _Section(title: l10n.taskState),
                    // A munkafolyamat állapotai egy sorban, görgethetően.
                    SingleChildScrollView(
                      key: const Key('taskStates'),
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        spacing: 8,
                        children: [
                          for (final st in states)
                            ChoiceChip(
                              key: Key('taskState-${st.id}'),
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              label: Text(stateLabel(st, l10n)),
                              labelStyle: TextStyle(
                                color: AppTheme.chipForeground(
                                  context,
                                  currentState == st.id,
                                ),
                              ),
                              showCheckmark: false,
                              selected: currentState == st.id,
                              onSelected: (_) => setState(() {
                                if (st.id == states.last.id) {
                                  _isDone = true;
                                } else {
                                  _isDone = false;
                                  _stateId = st.id;
                                }
                              }),
                            ),
                        ],
                      ),
                    ),
                  ],
                  _Section(title: l10n.taskLocation),
                  TaskLocationPicker(
                    value: _projectId,
                    onChanged: (v) => setState(() => _projectId = v),
                  ),
                  _Section(
                    title: _attachments.isEmpty
                        ? l10n.taskAttachments
                        : '${l10n.taskAttachments} (${_attachments.length})',
                  ),
                  AttachmentsSection(
                    attachments: _attachments,
                    uploading: _uploading,
                    error: _attachError,
                    onAdd: () => unawaited(_attach()),
                    onDrop: (files) => unawaited(_addFiles(files)),
                    onOpen: (a) => unawaited(_openAttachment(a)),
                    onRemove: _removeAttachment,
                  ),
                  if (!_isNew) ...[
                    const SizedBox(height: 24),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        key: const Key('taskDelete'),
                        style: TextButton.styleFrom(
                          foregroundColor: scheme.error,
                        ),
                        onPressed: _delete,
                        icon: const Icon(Icons.delete_outline),
                        label: Text(l10n.taskDeleteTitle),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(l10n.commonCancel),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: _save,
                        child: Text(
                          _isNew ? l10n.commonCreate : l10n.commonSave,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 8),
    child: Text(title, style: Theme.of(context).textTheme.labelLarge),
  );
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
