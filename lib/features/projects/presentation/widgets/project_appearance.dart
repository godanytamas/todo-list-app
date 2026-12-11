import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_svg/flutter_svg.dart';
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

  /// Feltöltött saját ikon: az `iconKey` ilyenkor egy data URI
  /// (`data:image/png;base64,…` vagy `data:image/svg+xml;base64,…`).
  static bool isCustom(String key) => key.startsWith('data:image/');

  /// A feltöltött ikon legnagyobb mérete (a projekt dokumentumában van).
  static const maxCustomIconBytes = 48 * 1024;

  /// Saját ikon kulcsa a fájl tartalmából; null, ha nem png/svg.
  static String? customKey(String fileName, Uint8List bytes) {
    final ext = fileName.toLowerCase().split('.').last;
    final mime = switch (ext) {
      'png' => 'image/png',
      'svg' => 'image/svg+xml',
      _ => null,
    };
    if (mime == null) return null;
    return 'data:$mime;base64,${base64Encode(bytes)}';
  }

  static final _decoded = <String, Uint8List>{};

  /// A saját ikon bájtjai (gyorsítótárazva, hogy ne villogjon).
  static Uint8List? customBytes(String key) {
    final hit = _decoded[key];
    if (hit != null) return hit;
    final comma = key.indexOf(',');
    if (comma < 0) return null;
    try {
      final bytes = base64Decode(key.substring(comma + 1));
      if (_decoded.length > 64) _decoded.clear();
      return _decoded[key] = bytes;
    } on FormatException {
      return null;
    }
  }
}

/// Feltöltött saját projekt-ikon (png vagy svg) a megadott méretben.
class ProjectCustomIcon extends StatelessWidget {
  const ProjectCustomIcon({super.key, required this.iconKey, this.size = 24});

  final String iconKey;
  final double size;

  @override
  Widget build(BuildContext context) {
    final bytes = ProjectAppearance.customBytes(iconKey);
    final fallback = Icon(Icons.broken_image_outlined, size: size);
    if (bytes == null) return fallback;
    final child = iconKey.startsWith('data:image/svg')
        ? SvgPicture.memory(
            bytes,
            width: size,
            height: size,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => fallback,
          )
        : Image.memory(
            bytes,
            width: size,
            height: size,
            fit: BoxFit.contain,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => fallback,
          );
    return SizedBox(width: size, height: size, child: child);
  }
}

/// A projekt ikonja önmagában (háttér nélkül): a beépített ikon a projekt
/// színével, vagy a feltöltött logó.
class ProjectGlyph extends StatelessWidget {
  const ProjectGlyph({
    super.key,
    required this.iconKey,
    required this.color,
    required this.size,
  });

  final String iconKey;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => ProjectAppearance.isCustom(iconKey)
      ? ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.2),
          child: ProjectCustomIcon(iconKey: iconKey, size: size),
        )
      : Icon(ProjectAppearance.icon(iconKey), color: color, size: size);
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
      alignment: Alignment.center,
      child: ProjectGlyph(
        iconKey: iconKey,
        color: color,
        size: ProjectAppearance.isCustom(iconKey) ? size * 0.7 : size * 0.55,
      ),
    );
  }
}
