import 'package:alpha_todo/app.dart';
import 'package:alpha_todo/core/providers/firebase_providers.dart';
import 'package:alpha_todo/core/router/app_router.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_kit/firebase_kit.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

const _user = AuthUser(
  uid: 'u1',
  email: 'teszt@example.com',
  displayName: 'Teszt Elek',
  emailVerified: true,
);

Future<FakeFirebaseFirestore> _seed() async {
  final db = FakeFirebaseFirestore();
  final root = db.collection('users').doc('u1');
  final now = DateTime.now();
  await root.collection('projects').doc('p1').set({
    'name': 'Otthon',
    'colorValue': 0xFF22A06B,
    'iconKey': 'home',
    'archived': false,
    'createdAt': now,
  });
  await root.collection('lists').doc('l1').set({
    'projectId': 'p1',
    'name': 'Bevásárlás',
    'createdAt': now,
  });
  Future<void> task(String id, String title, {bool done = false}) =>
      root.collection('tasks').doc(id).set({
        'projectId': 'p1',
        'listId': 'l1',
        'title': title,
        'isDone': done,
        'priority': 'none',
        'tags': <String>[],
        'subtasks': <Map<String, dynamic>>[],
        'createdAt': now,
      });
  await task('t1', 'Tej');
  await task('t2', 'Kenyér');
  await task('t3', 'Alma', done: true);
  return db;
}

Future<ProviderContainer> _pumpApp(
  WidgetTester tester,
  FakeFirebaseFirestore db, {
  Locale locale = const Locale('hu'),
  Size size = const Size(1280, 800),
}) async {
  await initializeDateFormatting();
  tester.platformDispatcher.localesTestValue = [locale];
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authStateProvider.overrideWith((ref) => Stream.value(_user)),
        userStoreProvider.overrideWithValue(
          UserScopedStore(uid: 'u1', firestore: db),
        ),
      ],
      child: const TodoApp(),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(TodoApp)));
}

void main() {
  testWidgets('oldalmenü: Főoldal, Projektek + projektek, Beállítások',
      (tester) async {
    final db = await _seed();
    await _pumpApp(tester, db);

    expect(find.text('Összesítő'), findsOneWidget);
    expect(find.text('PROJEKTEK'), findsOneWidget);
    expect(find.text('Otthon'), findsOneWidget);
    expect(find.text('Beállítások'), findsOneWidget);

    await tester.tap(find.text('Beállítások'));
    await tester.pumpAndSettle();
    expect(find.text('Profilom'), findsOneWidget);
  });

  testWidgets('angol nyelv', (tester) async {
    final db = await _seed();
    await _pumpApp(tester, db, locale: const Locale('en'));
    expect(find.text('Summary'), findsOneWidget);
    expect(find.text('PROJECTS'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text("Today's tasks"), findsOneWidget);
  });

  testWidgets(
      'kipipált feladat a helyén marad, a lista elhagyása után a lezártak közé kerül',
      (tester) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db);
    final router = container.read(appRouterProvider);

    router.go(AppRoutes.list('p1', 'l1'));
    await tester.pumpAndSettle();
    expect(find.text('Tej'), findsOneWidget);
    expect(find.text('Kenyér'), findsOneWidget);
    expect(find.text('Alma'), findsNothing, reason: 'a lezártak alapból csukva');
    expect(find.text('Lezárt feladatok (1)'), findsOneWidget);

    // Kipipáljuk a „Tej”-et: a listában marad.
    final tejTile = find.ancestor(of: find.text('Tej'), matching: find.byType(Card));
    await tester.tap(find.descendant(of: tejTile, matching: find.byType(Checkbox)));
    await tester.pumpAndSettle();
    expect(find.text('Tej'), findsOneWidget);
    expect(find.text('Lezárt feladatok (1)'), findsOneWidget);

    // Másik képernyőre megyünk, majd vissza: már a lezártak között van.
    router.go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();
    router.go(AppRoutes.list('p1', 'l1'));
    await tester.pumpAndSettle();
    expect(find.text('Tej'), findsNothing);
    expect(find.text('Lezárt feladatok (2)'), findsOneWidget);

    // Lenyitva látszanak az elvégzett feladatok.
    await tester.tap(find.text('Lezárt feladatok (2)'));
    await tester.pumpAndSettle();
    expect(find.text('Tej'), findsOneWidget);
    expect(find.text('Alma'), findsOneWidget);
  });

  testWidgets('telefonon az oldalmenü fiókként nyílik', (tester) async {
    final db = await _seed();
    await _pumpApp(tester, db, size: const Size(400, 800));
    expect(find.text('PROJEKTEK'), findsNothing);
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.text('PROJEKTEK'), findsOneWidget);
    await tester.tap(find.text('Otthon'));
    await tester.pumpAndSettle();
    expect(find.text('Bevásárlás'), findsOneWidget);
  });
}

