import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:firebase_kit/firebase_kit.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/settings/app_preferences.dart';
import 'core/widgets/config_error_app.dart';
import 'core/widgets/desktop_window.dart';
import 'firebase_options.dart';

Future<void> main() async {
  // A nem használt Lucide ikonsúlyok ne kerüljenek a buildbe.
  LucideIcons.forceCompileTimeTreeShaking();
  // Weben valódi útvonalak (`/project/…`) a `#/` helyett.
  usePathUrlStrategy();
  WidgetsFlutterBinding.ensureInitialized();
  // Telefonon csak álló helyzetben fut (tableten és asztali gépen szabad).
  final view = WidgetsBinding.instance.platformDispatcher.views.first;
  if (view.physicalSize.shortestSide / view.devicePixelRatio < 600) {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }
  await initializeDateFormatting();
  // macOS-en saját ablakfejléc (logó, név, napi cél) az ablak gombjai mellett.
  await DesktopWindow.setup();

  try {
    await FirebaseKit.initialize(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    runApp(ConfigErrorApp(error: e));
    return;
  }

  final prefs = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const TodoApp(),
    ),
  );
}
