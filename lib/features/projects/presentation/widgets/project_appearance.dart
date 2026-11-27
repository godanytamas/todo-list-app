import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

/// A projektekhez választható színek és ikonok (csak megjelenítés).
abstract final class ProjectAppearance {
  static const colors = AppColors.projectPalette;

  static const icons = <String, IconData>{
    'folder': Icons.folder_rounded,
    'work': Icons.work_rounded,
    'home': Icons.home_rounded,
    'person': Icons.person_rounded,
    'school': Icons.school_rounded,
    'shopping': Icons.shopping_cart_rounded,
    'fitness': Icons.fitness_center_rounded,
    'health': Icons.favorite_rounded,
    'travel': Icons.flight_rounded,
    'money': Icons.savings_rounded,
    'code': Icons.code_rounded,
    'design': Icons.brush_rounded,
    'book': Icons.menu_book_rounded,
    'music': Icons.music_note_rounded,
    'pets': Icons.pets_rounded,
    'car': Icons.directions_car_rounded,
    'family': Icons.family_restroom_rounded,
    'idea': Icons.lightbulb_rounded,
    'star': Icons.star_rounded,
    'rocket': Icons.rocket_launch_rounded,
  };

  static IconData icon(String key) => icons[key] ?? Icons.folder_rounded;
}

/// Kerek, színes projekt-ikon.
class ProjectAvatar extends StatelessWidget {
  const ProjectAvatar({
    super.key,
    required this.colorValue,
    required this.iconKey,
    this.size = 40,
  });

  final int colorValue;
  final String iconKey;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = Color(colorValue);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(
        ProjectAppearance.icon(iconKey),
        color: color,
        size: size * 0.55,
      ),
    );
  }
}
