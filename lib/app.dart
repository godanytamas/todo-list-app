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
import 'core/providers/firebase_providers.dart';
import 'features/notifications/application/notifications_providers.dart';
import 'features/notifications/application/push_service.dart';
import 'core/router/app_router.dart';
import 'features/notes/presentation/widgets/note_auto_lock.dart';
import 'features/sync/presentation/sync_conflicts_sheet.dart';
import 'features/sync/presentation/sync_status_bar.dart';
import 'features/tasks/application/tasks_providers.dart';
import 'features/update/presentation/required_update_gate.dart';
import 'features/tasks/presentation/widgets/task_editor_sheet.dart';
import 'core/settings/app_preferences.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/legacy_material_theme.dart';
import 'core/widgets/desktop_window.dart';
import 'features/navigation/presentation/desktop_title_bar.dart';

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
    // Bejelentkezés után push értesítések regisztrálása ezen az eszközön
    // (ha a beállításokban nincs kikapcsolva).
    ref.listenManual(currentUidProvider, (_, uid) {
      if (uid == null) return;
      _saveLocale();
      _syncPush();
    }, fireImmediately: true);
    ref.listenManual(pushOnDeviceProvider, (_, _) => _syncPush());
    ref.listenManual(localeProvider, (_, _) {
      if (ref.read(currentUidProvider) != null) _saveLocale();
    });
    // A szerver által elutasított írásokat jelezzük, hogy a szinkron hiba
    // ne maradjon észrevétlen.
    // macOS menü: Beállítások… (⌘,).
    DesktopWindow.onOpenSettings(
      () => ref.read(appRouterProvider).go(AppRoutes.settings),
    );
    _syncErrors = SyncErrors.stream.listen((e) {
      final messenger = _messenger.currentState;
      if (messenger == null || !messenger.mounted) return;
      final text = messenger.context.l10n.syncWriteFailed(e.code);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 10),
            persist: false,
            content: Text(text),
          ),
        );
    });
  }

  /// A push regisztráció a beállításhoz igazítva: bekapcsolva feliratkozik,
  /// kikapcsolva leiratkozik (a token törlődik az eszközök közül).
  void _syncPush() {
    if (!ref.read(pushEnabledProvider)) return;
    if (ref.read(currentUidProvider) == null) return;
    final repo = ref.read(notificationsRepositoryProvider);
    if (!ref.read(pushOnDeviceProvider)) {
      unawaited(PushService.instance.stop(repo));
      return;
    }
    unawaited(
      PushService.instance.start(
        repo,
        onForeground: _showForegroundPush,
        onOpenTask: (id) => unawaited(_openTask(id)),
        onOpenInvite: (id) =>
            unawaited(ref.read(appRouterProvider).push(AppRoutes.invite(id))),
      ),
    );
  }

  /// Előtérben érkező push: sáv az app alján, feladatnál „Megnyitás”.
  void _showForegroundPush(String title, String body, String? taskId) {
    final messenger = _messenger.currentState;
    if (messenger == null || !messenger.mounted) return;
    final l10n = messenger.context.l10n;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 10),
          persist: false,
          content: Text(body.isEmpty ? title : '$title: $body'),
          action: taskId == null
              ? null
              : SnackBarAction(
                  label: l10n.commonOpen,
                  onPressed: () => unawaited(_openTask(taskId)),
                ),
        ),
      );
  }

  /// Értesítésből: a feladat adatlapjának megnyitása, és a hozzá tartozó
  /// olvasatlan értesítések olvasottnak jelölése.
  Future<void> _openTask(String taskId) async {
    final task = await ref.read(tasksRepositoryProvider).get(taskId);
    final notifications = ref.read(notificationsRepositoryProvider);
    for (final n in ref.read(notificationsProvider).value ?? const []) {
      if (n.taskId == taskId && !n.read) {
        unawaited(notifications.markRead(n.id));
      }
    }
    final ctx = ref
        .read(appRouterProvider)
        .routerDelegate
        .navigatorKey
        .currentContext;
    if (task == null || ctx == null || !ctx.mounted) return;
    await showTaskEditor(ctx, projectId: task.projectId, initial: task);
  }

  /// Az ütköző módosítások áttekintése (a szinkron sávról).
  void _reviewConflicts() {
    final ctx = ref
        .read(appRouterProvider)
        .routerDelegate
        .navigatorKey
        .currentContext;
    if (ctx == null || !ctx.mounted) return;
    unawaited(showSyncConflictsSheet(ctx));
  }

  /// A szerver ezen a nyelven írja az értesítések szövegét.
  void _saveLocale() {
    final code =
        ref.read(localeProvider)?.languageCode ??
        WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    unawaited(
      ref.read(userStoreProvider).mergeProfile({
        'locale': code == 'hu' ? 'hu' : 'en',
      }),
    );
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
          // macOS-en felül a saját ablakfejléc (máshol nincs hatása).
          child: DesktopTitleBarFrame(
            // Kritikus frissítésnél az app helyett a frissítés panel.
            child: NoteAutoLock(
              router: router,
              child: RequiredUpdateGate(
                // Offline mód, szinkronizálás és ütközések jelzése felül.
                child: SyncStatusBar(
                  onReviewConflicts: _reviewConflicts,
                  child: child!,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
