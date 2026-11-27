import 'package:material_ui/material_ui.dart';

/// Az Alpha ToDo List logója (forrás: store/logo/).
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/branding/logo.png',
    width: size,
    height: size,
    filterQuality: FilterQuality.medium,
  );
}
