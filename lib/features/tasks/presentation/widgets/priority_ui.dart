import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../domain/priority.dart';

/// A prioritás megjelenítése (címke, szín).
extension PriorityUi on Priority {
  String label(AppLocalizations l10n) => switch (this) {
    Priority.none => l10n.priorityNone,
    Priority.low => l10n.priorityLow,
    Priority.medium => l10n.priorityMedium,
    Priority.high => l10n.priorityHigh,
    Priority.critical => l10n.priorityCritical,
  };

  Color color(ColorScheme scheme) => switch (this) {
    Priority.none => scheme.outline,
    Priority.low => const Color(0xFF2E9BF0),
    Priority.medium => const Color(0xFFF5B400),
    Priority.high => const Color(0xFFF97316),
    Priority.critical => const Color(0xFFE5484D),
  };

  IconData get icon =>
      this == Priority.none ? Icons.outlined_flag_rounded : Icons.flag_rounded;
}
