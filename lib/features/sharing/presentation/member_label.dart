import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../projects/domain/project.dart';

/// Egy tag megjelenített neve: „Te”, a neve / e-mail címe, vagy
/// „Közreműködő”, ha nem ismert (pl. azóta kilépett).
String memberLabel(
  AppLocalizations l10n,
  Project? project,
  String uid, {
  String? me,
}) {
  if (uid == me) return l10n.commonYou;
  final label = project?.memberInfo[uid]?.label ?? '';
  return label.isEmpty ? l10n.shareUnknownMember : label;
}

/// A projekt többi tagja (rólam nincs szó), név szerint.
List<ProjectMember> otherMembers(Project? project, String? me) {
  if (project == null) return const [];
  final list = [
    for (final id in project.members)
      if (id != me) project.memberInfo[id] ?? ProjectMember(uid: id),
  ]..sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
  return list;
}

/// Kis kör a tag kezdőbetűjével.
class MemberAvatar extends StatelessWidget {
  const MemberAvatar({super.key, required this.label, this.size = 28});

  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = label.trim();
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: scheme.primaryContainer,
      foregroundColor: scheme.onPrimaryContainer,
      child: Text(
        text.isEmpty ? '?' : text.characters.first.toUpperCase(),
        style: TextStyle(fontSize: size * 0.45, fontWeight: FontWeight.w600),
      ),
    );
  }
}
