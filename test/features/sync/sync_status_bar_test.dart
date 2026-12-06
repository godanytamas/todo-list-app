import 'dart:async';

import 'package:alpha_todo/core/l10n/l10n.dart';
import 'package:alpha_todo/core/providers/firebase_providers.dart';
import 'package:alpha_todo/features/sync/application/connectivity.dart';
import 'package:alpha_todo/features/sync/presentation/sync_indicator.dart';
import 'package:alpha_todo/features/sync/presentation/sync_status_bar.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('offline jelzés, majd szinkronizálás és kész', (tester) async {
    final online = StreamController<bool>();
    final pending = StreamController<int>();
    addTearDown(online.close);
    addTearDown(pending.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUidProvider.overrideWithValue(null),
          onlineProvider.overrideWith((ref) => online.stream),
          pendingWritesProvider.overrideWith((ref) => pending.stream),
        ],
        child: MaterialApp(
          locale: const Locale('hu'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          home: SyncStatusBar(
            onReviewConflicts: () {},
            child: const Scaffold(body: Text('tartalom')),
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('syncStatusBar')), findsNothing);

    online.add(false);
    pending.add(2);
    await tester.pump();
    expect(find.textContaining('Offline mód'), findsOneWidget);
    expect(find.textContaining('2 változás várakozik'), findsOneWidget);
    expect(find.text('tartalom'), findsOneWidget);

    online.add(true);
    await tester.pump();
    expect(find.textContaining('Szinkronizálás'), findsOneWidget);

    pending.add(0);
    await tester.pump();
    expect(
      find.textContaining('minden változás szinkronizálva'),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('syncStatusBar')), findsNothing);
  });

  test('az offline állapot csak késleltetve jelenik meg', () async {
    final source = StreamController<bool>();
    final values = <bool>[];
    final sub = debounceOffline(
      source.stream,
      delay: const Duration(milliseconds: 50),
    ).listen(values.add);
    source.add(false);
    source.add(true);
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(values, [true]);
    source.add(false);
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(values, [true, false]);
    await sub.cancel();
    await source.close();
  });

  testWidgets('jegyzet képernyő: a sáv helyett pipa / x a fejlécben', (
    tester,
  ) async {
    final online = StreamController<bool>();
    addTearDown(online.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUidProvider.overrideWithValue(null),
          onlineProvider.overrideWith((ref) => online.stream),
          pendingWritesProvider.overrideWith((ref) => Stream.value(1)),
          docPendingProvider.overrideWith((ref, path) => Stream.value(false)),
        ],
        child: MaterialApp(
          locale: const Locale('hu'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          home: SyncStatusBar(
            onReviewConflicts: () {},
            child: Scaffold(
              appBar: AppBar(title: const NoteSyncIndicator(noteId: 'n1')),
              body: const HideSyncBar(child: Text('szerkesztő')),
            ),
          ),
        ),
      ),
    );
    online.add(true);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('noteSynced')), findsOneWidget);

    online.add(false);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('noteNotSynced')), findsOneWidget);
    // A felső sáv nem jelenik meg, a szerkesztő a helyén marad.
    expect(find.byKey(const Key('syncStatusBar')), findsNothing);
    expect(find.text('szerkesztő'), findsOneWidget);
  });

  testWidgets('jegyzet mentése online: forgó jelző, majd pipa', (tester) async {
    final pending = StreamController<bool>();
    addTearDown(pending.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUidProvider.overrideWithValue(null),
          onlineProvider.overrideWith((ref) => Stream.value(true)),
          docPendingProvider.overrideWith((ref, path) => pending.stream),
        ],
        child: MaterialApp(
          locale: const Locale('hu'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          home: const Scaffold(body: NoteSyncIndicator(noteId: 'n1')),
        ),
      ),
    );
    pending.add(true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('noteSyncing')), findsOneWidget);
    expect(find.byKey(const ValueKey('noteNotSynced')), findsNothing);
    pending.add(false);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('noteSynced')), findsOneWidget);
  });
}
