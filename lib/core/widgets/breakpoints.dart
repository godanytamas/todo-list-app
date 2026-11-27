import 'package:material_ui/material_ui.dart';

abstract final class Breakpoints {
  static bool isWide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 720;

  static bool isExtraWide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 1100;
}
