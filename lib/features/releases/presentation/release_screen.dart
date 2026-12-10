import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_font_sizes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/adaptive_dropdown.dart';
import '../../../core/widgets/adaptive_pickers.dart';
import '../../../core/widgets/breakpoints.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/rich_text_editor.dart' show openExternalLink;
import '../../../core/widgets/tap_outside_unfocus.dart';
import '../../goals/presentation/daily_goal_chip.dart';
import '../../navigation/presentation/app_shell.dart';
import '../../projects/application/projects_providers.dart';
import '../../projects/presentation/widgets/project_breadcrumb.dart';
import '../../subscription/application/subscription_providers.dart';
import '../../subscription/presentation/pro_gate.dart';
import '../../tasks/application/attachment_billing.dart';
import '../../tasks/application/attachments.dart';
import '../../tasks/application/task_sorting.dart';
import '../../tasks/application/tasks_providers.dart';
import '../../tasks/domain/task_attachment.dart';
import '../../tasks/domain/todo_task.dart';
import '../../tasks/presentation/widgets/attachments_section.dart';
import '../../tasks/presentation/widgets/notes_editor.dart';
import '../../tasks/presentation/widgets/task_tile.dart';
import '../../timetracking/presentation/duration_format.dart';
import '../application/releases_providers.dart';
import '../domain/release.dart';
import 'widgets/release_ui.dart';

/// Egy release adatlapja (`/project/:projectId/release/:releaseId`): név,
/// állapot, dátumok, szín, leírás (release notes), dokumentumok és a
/// release feladatai a haladással. A módosítások a Mentés gombbal
/// mentődnek, az állapot azonnal.
class ReleaseScreen extends ConsumerStatefulWidget {
  const ReleaseScreen({
    super.key,
    required this.projectId,
    required this.releaseId,
  });

  final String projectId;
  final String releaseId;

  @override
  ConsumerState<ReleaseScreen> createState() => _ReleaseScreenState();
}

class _ReleaseScreenState extends ConsumerState<ReleaseScreen> {
  final _guard = _ReleaseGuard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final async = ref.watch(releaseByIdProvider(widget.releaseId));
    final release = async.value;
    final project = ref.watch(projectProvider(widget.projectId));
    if (release == null || project == null) {
      return Scaffold(
        appBar: AppBar(
          leading: shellMenuButton(context),
          actions: appBarActions(),
        ),
        body: async.isLoading
            ? const Center(child: CircularProgressIndicator())
            : EmptyState(icon: Icons.search_off, title: l10n.releaseNotFound),
      );
    }
    Future<void> back() async {
      if (!await _guard.confirmLeave() || !context.mounted) return;
      leaveRelease(context, widget.projectId);
    }

    return Scaffold(
      appBar: AppBar(
        leading: shellMenuButton(context),
        automaticallyImplyLeading: false,
        titleSpacing: Breakpoints.isWide(context) ? null : 8,
        title: ProjectBreadcrumb(
          project: project,
          subtitle: release.name,
          onBack: back,
          animateIn: releaseReturnTo != null,
        ),
        actions: appBarActions(),
      ),
      body: _ReleaseEditor(
        key: ValueKey('release-${release.id}'),
        release: release,
        guard: _guard,
      ),
    );
  }
}

class _ReleaseGuard {
  Future<bool> Function()? _confirm;

  Future<bool> confirmLeave() async => await _confirm?.call() ?? true;
}

class _ReleaseEditor extends ConsumerStatefulWidget {
  const _ReleaseEditor({super.key, required this.release, required this.guard});

  final Release release;
  final _ReleaseGuard guard;

  @override
  ConsumerState<_ReleaseEditor> createState() => _ReleaseEditorState();
}

class _ReleaseEditorState extends ConsumerState<_ReleaseEditor> {
  late final _name = TextEditingController(text: widget.release.name);
  late final _notes = NotesController(
    deltaJson: widget.release.notesDelta,
    plainText: widget.release.notes,
  );
  late DateTime? _target = widget.release.targetDate;
  late DateTime? _start = widget.release.startDate;
  late final int? _color = widget.release.colorValue;
  late ReleaseStatus _status = widget.release.status;
  late List<TaskAttachment> _attachments = [...widget.release.attachments];

  /// Mentés nélkül bezárva a feltöltöttek törlődnek, mentéskor az
  /// eltávolítottak.
  final _uploaded = <TaskAttachment>[];
  final _removed = <TaskAttachment>[];
  int _uploading = 0;
  String? _attachError;
  late final AttachmentActions _files = ref.read(attachmentActionsProvider);
  bool _nameError = false;
  late Release _saveBase = widget.release;
  late String _baseline;
  bool _wasDirty = false;
  bool _discarded = false;

  String get _projectId => widget.release.projectId;

  String _signature() => jsonEncode({
    'name': _name.text.trim(),
    'notes': _notes.deltaJson,
    'target': _target?.toIso8601String(),
    'start': _start?.toIso8601String(),
    'color': _color,
    'attachments': [for (final a in _attachments) a.id],
  });

  bool get _dirty => !_discarded && _signature() != _baseline;

  void _onEdit() {
    final dirty = _dirty;
    if (dirty != _wasDirty && mounted) setState(() => _wasDirty = dirty);
  }

  @override
  void initState() {
    super.initState();
    _baseline = _signature();
    _name.addListener(_onEdit);
    _notes.quillController.addListener(_onEdit);
    widget.guard._confirm = _confirmDiscard;
  }

  @override
  void dispose() {
    if (widget.guard._confirm == _confirmDiscard) widget.guard._confirm = null;
    if (_uploaded.isNotEmpty) _files.deleteAll(_uploaded);
    _name.dispose();
    _notes.dispose();
    super.dispose();
  }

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

  Future<DateTime?> _pick(DateTime? initial) {
    final now = DateTime.now();
    return showAdaptiveDatePicker(
      context,
      initialDate: initial ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10),
    );
  }

  void _setStatus(ReleaseStatus s) {
    if (s == _status) return;
    setState(() => _status = s);
    unawaited(ref.read(releasesRepositoryProvider).setStatus(_saveBase, s));
    _saveBase = _saveBase.copyWith(status: s);
  }

  Future<void> _attach() async {
    final List<PlatformFile> files;
    try {
      files = await FilePicker.pickFiles(dialogTitle: context.l10n.taskAttach);
    } catch (e) {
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

  /// Ugyanúgy, mint a feladat csatolmányai: a projekt tulajdonosának (vagy
  /// a csapatnak) a kvótájába számít; a szerver is ellenőrzi.
  Future<void> _addFiles(List<PendingAttachment> files) async {
    if (!mounted || files.isEmpty) return;
    final l10n = context.l10n;
    setState(() => _attachError = null);
    void say(String m) {
      if (mounted) setState(() => _attachError = m);
    }

    final billing = AttachmentBilling.of(ref, _projectId);
    final limits = billing.limits;
    if (!limits.uploads) {
      await showProRequired(context, l10n.proUploads);
      return;
    }
    if (billing.teamQuotaFull) {
      say(l10n.taskAttachQuotaFull);
      return;
    }
    var used = billing.ownUsed;
    final maxMb = (limits.maxFileBytes / (1024 * 1024)).round();
    final room = Release.maxAttachments - _attachments.length - _uploading;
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
      if (used != null && used + size > limits.storageQuotaBytes) {
        say(l10n.taskAttachQuotaFull);
        continue;
      }
      if (used != null) used += size;
      if (!mounted) return;
      setState(() => _uploading++);
      try {
        final a = await _files.upload(
          taskId: widget.release.id,
          folder: 'releases',
          name: f.name,
          bytes: await f.read(),
          billTo: billing.billTo,
          maxBytes: limits.maxFileBytes,
        );
        _uploaded.add(a);
        if (mounted) setState(() => _attachments = [..._attachments, a]);
      } on AttachmentTooLarge {
        say(l10n.taskAttachTooLarge(f.name, maxMb));
      } on AttachmentNotAllowed {
        say(l10n.taskAttachNotAllowed);
      } catch (e) {
        debugPrint('Release attachment upload failed: $e');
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

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = true);
      return;
    }
    if (_uploading > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.taskAttachWait), persist: false),
      );
      return;
    }
    final start = _start;
    final target = _target;
    final next = _saveBase.copyWith(
      name: name,
      status: _status,
      notes: _notes.plainText,
      notesDelta: () => _notes.deltaJson,
      targetDate: () => target,
      // A kezdet csak a céldátum előtt értelmes.
      startDate: () => start != null && target != null && start.isBefore(target)
          ? start
          : null,
      colorValue: () => _color,
      attachments: _attachments,
    );
    unawaited(
      ref.read(releasesRepositoryProvider).save(next, previous: _saveBase),
    );
    _saveBase = next;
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
        SnackBar(content: Text(context.l10n.releaseSaved), persist: false),
      );
  }

  Future<void> _delete(List<TodoTask> tasks) async {
    final l10n = context.l10n;
    final ok = await showConfirmDialog(
      context,
      title: l10n.releaseDeleteTitle,
      message: l10n.releaseDeleteMessage,
    );
    if (!ok || !mounted) return;
    final repo = ref.read(tasksRepositoryProvider);
    // A feladatok visszakerülnek a Backlogba.
    for (final t in tasks) {
      unawaited(repo.setRelease(t, null));
    }
    unawaited(ref.read(releasesRepositoryProvider).delete(widget.release.id));
    _uploaded.clear();
    _files.deleteAll([..._attachments, ..._removed]);
    setState(() => _discarded = true);
    leaveRelease(context, _projectId);
  }

  /// Feladat kivétele a release-ből (megerősítés után vissza a Backlogba).
  Future<void> _removeTask(TodoTask t) async {
    final l10n = context.l10n;
    final ok = await showConfirmDialog(
      context,
      title: l10n.releaseRemoveTaskTitle,
      message: l10n.releaseRemoveTaskMessage(t.title),
      confirmLabel: l10n.releaseRemoveTask,
    );
    if (!ok || !mounted) return;
    unawaited(ref.read(tasksRepositoryProvider).setRelease(t, null));
  }

  Future<void> _addTasks(List<TodoTask> backlog) async {
    final picked = await showAdaptiveForm<TodoTask>(
      context,
      builder: (_) => _AddTaskPicker(tasks: backlog),
    );
    if (picked != null) {
      unawaited(
        ref.read(tasksRepositoryProvider).setRelease(picked, widget.release.id),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final project = ref.watch(projectProvider(_projectId));
    final enabled = ref.watch(releasesEnabledProvider(_projectId));
    final locked = (project?.locked ?? true) || !enabled;
    final attachLimits = ref.watch(projectOwnerLimitsProvider(_projectId));
    final all = ref.watch(projectTasksProvider(_projectId)).value ?? const [];
    final tasks = [
      for (final t in all)
        if (t.releaseId == widget.release.id && !t.isClosed) t,
    ]..sort(TaskSorting.compare);
    final backlog = [
      for (final t in all)
        if (t.releaseId == null && !t.isDone) t,
    ]..sort(TaskSorting.compare);
    final progress = ReleaseProgress.of(widget.release.id, tasks);
    final projectColor = project?.colorValue ?? AppColors.brand.toARGB32();
    // A release mindig a projekt színét használja.
    final color = Color(projectColor);
    final errorBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppTheme.controlRadius),
      borderSide: BorderSide(color: scheme.error, width: 1.5),
    );
    final preview = Release(
      id: widget.release.id,
      projectId: _projectId,
      name: _name.text,
      status: _status,
      targetDate: _target,
    );

    Widget section(String title, {Widget? trailing}) => Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.labelLarge?.copyWith(
                fontSize: AppFontSizes.taskEditorSectionTitle,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );

    Widget dateChip({
      required Key key,
      required IconData icon,
      required String empty,
      required DateTime? value,
      required ValueChanged<DateTime?> onChanged,
    }) => InputChip(
      key: key,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      avatar: Icon(
        icon,
        size: 18,
        color: AppTheme.chipForeground(context, value != null),
      ),
      labelStyle: TextStyle(
        color: AppTheme.chipForeground(context, value != null),
      ),
      deleteIconColor: AppTheme.chipForeground(context, value != null),
      label: Text(value == null ? empty : formatReleaseDate(value)),
      selected: value != null,
      showCheckmark: false,
      onPressed: () async {
        final d = await _pick(value);
        if (d != null) onChanged(d);
      },
      onDeleted: value == null ? null : () => onChanged(null),
    );

    final main = <Widget>[
      TextField(
        key: const Key('releaseNameField'),
        controller: _name,
        onChanged: (_) {
          if (_nameError) setState(() => _nameError = false);
        },
        decoration: InputDecoration(
          hintText: l10n.releaseNameHint,
          errorText: _nameError ? l10n.releaseNameRequired : null,
          errorBorder: errorBorder,
          focusedErrorBorder: errorBorder,
        ),
        style: AppTheme.taskFieldStyle(context),
      ),
      const SizedBox(height: 12),
      NotesEditor(
        controller: _notes,
        placeholder: l10n.releaseNotesHint,
        toolbarKey: const Key('releaseNotesToolbar'),
      ),
      section(
        _attachments.isEmpty
            ? l10n.releaseDocuments
            : '${l10n.releaseDocuments} (${_attachments.length})',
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

    final taskList = <Widget>[
      section(
        l10n.releaseTasks,
        trailing: locked
            ? null
            : TextButton.icon(
                key: const Key('releaseAddTask'),
                onPressed: () => unawaited(_addTasks(backlog)),
                icon: const Icon(Icons.add, size: 18),
                label: Text(l10n.releaseAddTask),
              ),
      ),
      Row(
        spacing: 12,
        children: [
          Expanded(
            child: ReleaseProgressBar(progress: progress, color: color),
          ),
          Text(
            l10n.releaseProgress(
              progress.done,
              progress.total,
              (progress.ratio * 100).round(),
            ),
            key: const Key('releaseDetailProgress'),
            style: TextStyle(
              fontSize: AppFontSizes.releaseMeta,
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (progress.minutes > 0)
            Text(
              formatMinutes(l10n, progress.minutes),
              style: TextStyle(
                fontSize: AppFontSizes.releaseMeta,
                color: scheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
      const SizedBox(height: 12),
      if (tasks.isEmpty)
        Text(
          l10n.releaseNoTasks,
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      for (final t in tasks)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: TaskTile(
            task: t,
            showState: true,
            // A kivétel gombja a kártyán belül, jobb oldalon.
            trailing: locked
                ? null
                : IconButton(
                    key: Key('releaseRemoveTask-${t.id}'),
                    tooltip: l10n.releaseRemoveTask,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.delete_outline, size: 20),
                    onPressed: () => unawaited(_removeTask(t)),
                  ),
          ),
        ),
    ];

    final side = <Widget>[
      section(l10n.releaseStatus),
      AdaptiveDropdown<ReleaseStatus>(
        key: ValueKey('releaseStatus-$_status'),
        fieldKey: const Key('releaseStatus'),
        value: _status,
        sheetTitle: l10n.releaseStatus,
        items: [
          for (final s in ReleaseStatus.values)
            DropdownMenuItem(
              value: s,
              child: Row(
                spacing: 8,
                children: [
                  Icon(
                    releaseStatusIcon(s),
                    size: 18,
                    color: releaseStatusColor(s),
                  ),
                  Text(releaseStatusLabel(s, l10n)),
                ],
              ),
            ),
        ],
        onChanged: (s) {
          if (s != null) _setStatus(s);
        },
      ),
      if (preview.isOverdue(DateTime.now())) ...[
        const SizedBox(height: 8),
        ReleaseDateLabel(release: preview),
      ],
      section(l10n.releaseDates),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          dateChip(
            key: const Key('releaseStartDate'),
            icon: Icons.play_arrow_outlined,
            empty: l10n.releaseStartDate,
            value: _start,
            onChanged: (d) => setState(() => _start = d),
          ),
          dateChip(
            key: const Key('releaseTargetDate'),
            icon: Icons.flag_outlined,
            empty: l10n.releaseTargetDate,
            value: _target,
            onChanged: (d) => setState(() => _target = d),
          ),
        ],
      ),
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(
          l10n.releaseDatesHint,
          style: TextStyle(
            fontSize: AppFontSizes.taskEditorHint,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ),
    ];

    final deleteButton = Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        key: const Key('releaseDelete'),
        style: TextButton.styleFrom(foregroundColor: scheme.error),
        onPressed: () => unawaited(_delete(tasks)),
        icon: const Icon(Icons.delete_outline),
        label: Text(l10n.releaseDeleteTitle),
      ),
    );

    Widget lockable(Widget child) => locked
        ? AbsorbPointer(
            key: const Key('releaseLocked'),
            child: Opacity(opacity: 0.55, child: child),
          )
        : child;

    final saveButton = FilledButton(
      key: const Key('releaseSave'),
      onPressed: _dirty && !locked ? _save : null,
      child: Text(l10n.commonSave),
    );

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmDiscard() && mounted) {
          leaveRelease(this.context, _projectId);
        }
      },
      child: TapOutsideUnfocus(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final twoColumns = constraints.maxWidth >= 960;
            final pad = Breakpoints.isWide(context) ? 24.0 : 16.0;
            final banner = !enabled
                ? MaterialBanner(
                    key: const Key('releaseProBanner'),
                    leading: const Icon(Icons.workspace_premium_outlined),
                    content: Text(l10n.proReleases),
                    actions: [
                      TextButton(
                        onPressed: () => unawaited(
                          showProRequired(context, l10n.proReleases),
                        ),
                        child: Text(l10n.proLearnMore),
                      ),
                    ],
                  )
                : null;
            final sidePanel = Container(
              key: const Key('releaseProperties'),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ...side,
                  const SizedBox(height: 16),
                  if (twoColumns) ...[saveButton, const SizedBox(height: 8)],
                  deleteButton,
                ],
              ),
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ?banner,
                Expanded(
                  child: SingleChildScrollView(
                    key: const Key('releaseEditorList'),
                    padding: EdgeInsets.fromLTRB(pad, 12, pad, 32),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1180),
                        child: twoColumns
                            ? Row(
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
                                        ...taskList,
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 32),
                                  SizedBox(
                                    width: 340,
                                    child: lockable(sidePanel),
                                  ),
                                ],
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  lockable(
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        ...main.take(2),
                                        ...side,
                                        ...main.skip(2),
                                      ],
                                    ),
                                  ),
                                  ...taskList,
                                  const SizedBox(height: 24),
                                  lockable(deleteButton),
                                ],
                              ),
                      ),
                    ),
                  ),
                ),
                if (!twoColumns && !locked)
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

/// Meglévő feladat kiválasztása a release-hez: szöveges keresővel.
class _AddTaskPicker extends StatefulWidget {
  const _AddTaskPicker({required this.tasks});

  final List<TodoTask> tasks;

  @override
  State<_AddTaskPicker> createState() => _AddTaskPickerState();
}

class _AddTaskPickerState extends State<_AddTaskPicker> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final q = _query.text.trim().toLowerCase();
    final matches = q.isEmpty
        ? widget.tasks
        : [
            for (final t in widget.tasks)
              if (t.title.toLowerCase().contains(q)) t,
          ];
    return AdaptiveForm(
      key: const Key('releaseAddTaskSheet'),
      title: Text(l10n.releaseAddTask),
      // Fix szélesség: a párbeszédablak a tartalom saját szélességét
      // kérdezi, amit egy (görgethető) lista nem tud megadni.
      content: SizedBox(
        width: Breakpoints.isWide(context)
            ? AdaptiveForm.standardWidth
            : double.infinity,
        child: widget.tasks.isEmpty
            ? Text(l10n.releaseBacklogEmpty)
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    key: const Key('releaseAddTaskSearch'),
                    controller: _query,
                    autofocus: Breakpoints.isWide(context),
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      isDense: true,
                      prefixIcon: const Icon(Icons.search, size: 20),
                      hintText: l10n.releaseAddTaskSearchHint,
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Fix magasság: kereséskor nem ugrál, sok feladatnál sem nő túl.
                  SizedBox(
                    height: math.min(
                      360,
                      MediaQuery.sizeOf(context).height * 0.45,
                    ),
                    child: matches.isEmpty
                        ? Center(
                            child: Text(
                              l10n.searchNoResults,
                              textAlign: TextAlign.center,
                            ),
                          )
                        : ListView(
                            children: [
                              for (final t in matches)
                                ListTile(
                                  key: Key('releaseAddTask-${t.id}'),
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  leading: const Icon(Icons.add_circle_outline),
                                  title: Text(
                                    t.title,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  onTap: () => Navigator.pop(context, t),
                                ),
                            ],
                          ),
                  ),
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
      ],
    );
  }
}
