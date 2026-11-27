import 'package:firebase_kit/firebase_kit.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/widgets/config_error_app.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Intl.defaultLocale = 'hu';
  await initializeDateFormatting('hu');

  try {
    await FirebaseKit.initialize(options: DefaultFirebaseOptions.currentPlatform);
  } catch (e) {
    runApp(ConfigErrorApp(error: e));
    return;
  }

  runApp(const ProviderScope(child: TodoApp()));
}
