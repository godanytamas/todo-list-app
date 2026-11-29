import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/widgets/blob_decoration.dart';
import '../../domain/project.dart';
import 'project_appearance.dart';

class ProjectCard extends StatelessWidget {
  const ProjectCard({
    super.key,
    required this.project,
    required this.openCount,
    required this.onTap,
  });

  final Project project;
  final int openCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Színes kártya a projekt színével, díszítő folttal a sarokban; az
    // archivált projekt visszafogott.
    final color = project.archived
        ? theme.colorScheme.surfaceContainerHighest
        : Color(project.colorValue);
    final fg = project.archived ? theme.colorScheme.onSurface : onColor(color);
    return Card(
      color: color,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            BlobDecoration(
              color: Colors.black.withValues(alpha: 0.12),
              secondary: Colors.white.withValues(alpha: 0.25),
              seed: project.name.hashCode,
              scale: 1.4,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: fg.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(
                        AppTheme.controlRadius,
                      ),
                    ),
                    child: Icon(
                      ProjectAppearance.icon(project.iconKey),
                      color: fg,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          project.name,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: fg,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          project.archived
                              ? context.l10n.projectArchivedLabel
                              : context.l10n.projectOpenTasks(openCount),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: fg.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: fg),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
