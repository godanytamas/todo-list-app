import 'package:material_ui/material_ui.dart';

/// Az alkalmazás egységes haladás sávja (mint az időkimutatásban): vékony,
/// lekerekített, a téma színeivel.
class AppProgressBar extends StatelessWidget {
  const AppProgressBar({super.key, required this.value});

  /// 0..1
  final double value;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(4),
    child: LinearProgressIndicator(value: value, minHeight: 4),
  );
}
