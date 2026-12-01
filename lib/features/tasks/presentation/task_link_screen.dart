import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/empty_state.dart';
import '../../goals/presentation/daily_goal_chip.dart';
import '../../home/presentation/home_screen.dart';
import '../../navigation/presentation/app_shell.dart';
import '../../projects/application/folder_lock_providers.dart';
import '../../projects/presentation/project_detail_screen.dart';
import '../application/tasks_providers.dart';
import '../domain/todo_task.dart';
import 'widgets/task_editor_sheet.dart';

/// A feladat címe (`/task/:taskId`): a feladat helye (projekt, mappa vagy
/// a főoldal a gyors listás feladatnál) nyílik meg, rajta a feladat
/// adatlapjával. Bezáráskor a cím a helyére vált.
class TaskLinkScreen extends ConsumerStatefulWidget {
  const TaskLinkScreen({super.key, required this.taskId});

  final String taskId;

  @override
  ConsumerState<TaskLinkScreen> createState() => _TaskLinkScreenState();
}

class _TaskLinkScreenState extends ConsumerState<TaskLinkScreen> {
  bool _opened = false;

  static String _location(TodoTask t) {
    if (t.projectId.isEmpty) return AppRoutes.home;
    if (t.listId.isEmpty) return AppRoutes.project(t.projectId);
    return AppRoutes.list(t.projectId, t.listId);
  }

  void _open(TodoTask task) {
    if (_opened) return;
    _opened = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final router = GoRouter.of(context);
      // Zárolt mappa feladata: a mappa nyílik meg a feloldó képernyővel.
      if (ref.read(lockedListIdsProvider).contains(task.listId)) {
        router.go(_location(task));
        return;
      }
      await showTaskEditor(
        context,
        projectId: task.projectId,
        listId: task.listId,
        initial: task,
      );
      if (!mounted) return;
      final here = router.routerDelegate.currentConfiguration.uri.path;
      if (here == AppRoutes.task(widget.taskId)) {
        router.go(_location(task));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(taskByIdProvider(widget.taskId));
    final task = async.value;
    if (task == null) {
      if (async.isLoading) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      return Scaffold(
        appBar: AppBar(
          leading: shellMenuButton(context),
          actions: appBarActions(),
        ),
        body: EmptyState(
          icon: Icons.search_off,
          title: context.l10n.notificationsTaskMissing,
        ),
      );
    }
    _open(task);
    if (task.projectId.isEmpty) return const HomeScreen();
    return ProjectDetailScreen(
      projectId: task.projectId,
      listId: task.listId.isEmpty ? null : task.listId,
    );
  }
}
