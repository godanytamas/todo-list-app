import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/breakpoints.dart';
import '../../../core/widgets/empty_state.dart';
import '../../goals/presentation/daily_goal_chip.dart';
import '../../navigation/presentation/app_shell.dart';
import '../../projects/application/projects_providers.dart';
import '../../projects/presentation/widgets/project_breadcrumb.dart';
import '../application/tasks_providers.dart';
import 'widgets/task_editor_sheet.dart';

/// Egy feladat adatlapja teljes képernyőn (`/task/:taskId`). A fejléc
/// mutatja, hol vagy (vissza • Projekt / Feladat).
class TaskLinkScreen extends ConsumerStatefulWidget {
  const TaskLinkScreen({super.key, required this.taskId});

  final String taskId;

  @override
  ConsumerState<TaskLinkScreen> createState() => _TaskLinkScreenState();
}

class _TaskLinkScreenState extends ConsumerState<TaskLinkScreen> {
  /// Mentetlen módosításnál a vissza gomb előbb rákérdez.
  final _guard = TaskEditorGuard();

  @override
  Widget build(BuildContext context) {
    final taskId = widget.taskId;
    final l10n = context.l10n;
    final async = ref.watch(taskByIdProvider(taskId));
    final task = async.value;
    if (task == null) {
      return Scaffold(
        appBar: AppBar(
          leading: shellMenuButton(context),
          actions: appBarActions(),
        ),
        body: async.isLoading
            ? const Center(child: CircularProgressIndicator())
            : EmptyState(
                icon: Icons.search_off,
                title: l10n.notificationsTaskMissing,
              ),
      );
    }
    final project = task.projectId.isEmpty
        ? null
        : ref.watch(projectProvider(task.projectId));
    Future<void> back() async {
      if (!await _guard.confirmLeave() || !context.mounted) return;
      leaveTask(context, task);
    }

    final title = task.title.isEmpty ? l10n.taskEdit : task.title;
    return Scaffold(
      appBar: AppBar(
        leading: shellMenuButton(context),
        // A vissza gomb a fejléc címében van (mint a jegyzeteknél).
        automaticallyImplyLeading: false,
        titleSpacing: Breakpoints.isWide(context) ? null : 8,
        title: project != null
            ? ProjectBreadcrumb(
                project: project,
                subtitle: title,
                onBack: back,
                // Alkalmazáson belülről nyitva a vissza gomb beúszik.
                animateIn: taskReturnTo != null,
              )
            : Row(
                children: [
                  IconButton(
                    key: const Key('taskBack'),
                    tooltip: MaterialLocalizations.of(context)
                        .backButtonTooltip,
                    icon: const Icon(Icons.arrow_back),
                    onPressed: back,
                  ),
                  const SizedBox(width: 4),
                  Expanded(child: Text(title, overflow: TextOverflow.ellipsis)),
                ],
              ),
        actions: appBarActions(),
      ),
      body: TaskEditorSheet(
        key: ValueKey('task-${task.id}'),
        task: task,
        guard: _guard,
      ),
    );
  }
}
