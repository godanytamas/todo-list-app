import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Material Symbols ikonok, amelyek nincsenek a Flutter `Icons` között
/// (SVG útvonalként, 960-as nézetdobozban).
abstract final class AppSymbols {
  /// team_dashboard (kitöltve).
  static const teamDashboardFilled =
      'M200-120q-33 0-56.5-23.5T120-200v-250h280v330H200Zm280 0v-330h360v250'
      'q0 33-23.5 56.5T760-120H480ZM120-530v-230q0-33 23.5-56.5T200-840h560'
      'q33 0 56.5 23.5T840-760v230H120Z';

  /// team_dashboard (körvonalas).
  static const teamDashboard =
      'M200-120q-33 0-56.5-23.5T120-200v-560q0-33 23.5-56.5T200-840h560q33 0 '
      '56.5 23.5T840-760v560q0 33-23.5 56.5T760-120H200Zm200-80v-240H200v240'
      'h200Zm80 0h280v-240H480v240ZM200-520h560v-240H200v240Z';
}

/// Egy [AppSymbols] útvonal ikonként (a környező ikon színével, méretével).
class SymbolIcon extends StatelessWidget {
  const SymbolIcon(this.path, {super.key, this.size, this.color});

  final String path;
  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final s = size ?? theme.size ?? 24;
    return SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 -960 960 960">'
      '<path d="$path"/></svg>',
      width: s,
      height: s,
      colorFilter: ColorFilter.mode(
        color ?? theme.color ?? Colors.black,
        BlendMode.srcIn,
      ),
    );
  }
}
