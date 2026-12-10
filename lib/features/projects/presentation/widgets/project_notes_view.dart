import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_font_sizes.dart';
import '../../../../core/widgets/page_width.dart';
import '../../../notes/application/notes_providers.dart';
import '../../../notes/domain/project_note.dart';
import '../../../notes/presentation/widgets/note_card.dart';
import '../../domain/project.dart';

/// A projekt jegyzetei listában (a legutóbb módosított elöl), fölötte az
/// „Új jegyzet” gomb, alul az archivált jegyzetek linkje.
class ProjectNotesView extends ConsumerWidget {
  const ProjectNotesView({super.key, required this.project});

  final Project project;

  /// A legutóbb módosított jegyzet elöl.
  static List<ProjectNote> sorted(List<ProjectNote> notes) {
    DateTime at(ProjectNote n) =>
        n.updatedAt ?? n.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    return [...notes]..sort((a, b) => at(b).compareTo(at(a)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final notes = sorted(
      ref.watch(projectNotesProvider(project.id)).value ?? const [],
    );
    final archived =
        ref.watch(archivedNotesProvider(project.id)).value?.length ?? 0;
    final color = Color(project.colorValue);
    return PageGutterBuilder(
      builder: (context, gutter) => ListView(
        key: const Key('projectNotesList'),
        padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 96),
        children: [
          // Nincs szakaszcím; jobbra az „Új jegyzet” gomb.
          if (!project.locked)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: NewNoteButton(projectId: project.id),
              ),
            ),
          if (notes.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  l10n.notesEmpty,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: AppFontSizes.taskListEmpty,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          for (final note in notes)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: NoteRow(note: note, color: color),
            ),
          if (archived > 0)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: TextButton.icon(
                  key: const Key('archivedNotesLink'),
                  style: TextButton.styleFrom(
                    foregroundColor: theme.colorScheme.onSurfaceVariant,
                  ),
                  onPressed: () =>
                      context.go(AppRoutes.archivedNotes(project.id)),
                  icon: const Icon(Icons.archive_outlined, size: 18),
                  label: Text(l10n.notesArchivedLink(archived)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
