import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Veszélyes művelet kártyája (pl. profil vagy csapat törlése): fehér
/// kártya, balra zárt piros ikon és szöveg, a hover mint a
/// feladatkártyáké.
class DangerCard extends StatelessWidget {
  const DangerCard({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;

  /// null: letiltva.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        enabled: onTap != null,
        hoverColor: AppTheme.cardHover(context),
        leading: Icon(icon, color: error),
        title: Text(label, style: TextStyle(color: error)),
        onTap: onTap,
      ),
    );
  }
}
