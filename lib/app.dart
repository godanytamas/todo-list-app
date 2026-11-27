import 'dart:async';

import 'package:firebase_kit/firebase_kit.dart';
// A flutter_quill még a régi material könyvtárat használja.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as fm;
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_quill/flutter_quill.dart'
    show FlutterQuillLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'core/l10n/l10n.dart';
import 'core/router/app_router.dart';
import 'core/settings/app_preferences.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/legacy_material_theme.dart';

class TodoApp extends ConsumerStatefulWidget {
  const TodoApp({super.key});

  @override
  ConsumerState<TodoApp> createState() => _TodoAppState();
}

class _TodoAppState extends ConsumerState<TodoApp> {
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<SyncError>? _syncErrors;

  @override
  void initState() {
    super.initState();
    // A szerver által elutasított írásokat jelezzük, hogy a szinkron hiba
    // ne maradjon észrevétlen.
    _syncErrors = SyncErrors.stream.listen((e) {
      final messenger = _messenger.currentState;
      if (messenger == null || !messenger.mounted) return;
      final text = messenger.context.l10n.syncWriteFailed(e.code);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text)));
    });
  }

  @override
  void dispose() {
    _syncErrors?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      scaffoldMessengerKey: _messenger,
      onGenerateTitle: (context) => context.l10n.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ref.watch(themeModeProvider),
      locale: ref.watch(localeProvider),
      routerConfig: router,
      // A nyelv alapból a rendszer beállítását követi (magyar vagy angol,
      // egyébként angol); a beállításokban felülírható.
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        FlutterQuillLocalizations.delegate,
      ],
      builder: (context, child) {
        // A dátumformázás (intl) a felület nyelvét követi.
        Intl.defaultLocale = Localizations.localeOf(context).languageCode;
        // A flutter/material alapú csomagok (jegyzet szerkesztő) is az app
        // színeit kapják.
        return fm.Theme(
          data: LegacyMaterialTheme.from(Theme.of(context)),
          child: child!,
        );
      },
    );
  }
}
