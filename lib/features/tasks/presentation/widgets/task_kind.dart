import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../projects/domain/project_state.dart';
import '../../domain/todo_task.dart';

/// A feladat típusának ikonja, színe és neve.
IconData taskTypeIcon(TaskType t) => switch (t) {
  TaskType.task => Icons.task_alt_rounded,
  TaskType.bug => Icons.bug_report_outlined,
  TaskType.question => Icons.help_outline_rounded,
};

Color taskTypeColor(TaskType t, ColorScheme scheme) => switch (t) {
  TaskType.task => scheme.primary,
  TaskType.bug => AppColors.urgent,
  TaskType.question => AppColors.sky,
};

String taskTypeLabel(TaskType t, AppLocalizations l10n) => switch (t) {
  TaskType.task => l10n.taskTypeTask,
  TaskType.bug => l10n.taskTypeBug,
  TaskType.question => l10n.taskTypeQuestion,
};

/// Az állapot neve; az alapállapotok a felület nyelvén.
String stateLabel(ProjectState s, AppLocalizations l10n) {
  if (s.name.trim().isNotEmpty) return s.name;
  return switch (s.id) {
    ProjectStates.todo => l10n.stateTodo,
    ProjectStates.done => l10n.stateDone,
    _ => s.id,
  };
}
