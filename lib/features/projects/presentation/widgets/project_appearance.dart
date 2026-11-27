import 'package:material_ui/material_ui.dart';

/// A projektekhez választható színek és ikonok (csak megjelenítés).
abstract final class ProjectAppearance {
  static const colors = <int>[
    0xFF4F6BED, // indigó
    0xFF2E9BF0, // kék
    0xFF14B8A6, // türkiz
    0xFF22A06B, // zöld
    0xFF84CC16, // lime
    0xFFF5B400, // sárga
    0xFFF97316, // narancs
    0xFFEF4444, // piros
    0xFFEC4899, // rózsaszín
    0xFFA855F7, // lila
    0xFF8B5E3C, // barna
    0xFF64748B, // pala
  ];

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
