import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:alpha_todo/app.dart';
import 'package:alpha_todo/core/l10n/l10n.dart';
import 'package:alpha_todo/core/providers/firebase_providers.dart';
import 'package:alpha_todo/core/router/app_router.dart';
import 'package:alpha_todo/core/widgets/desktop_window.dart';
import 'package:alpha_todo/core/settings/app_preferences.dart';
import 'package:alpha_todo/core/theme/app_colors.dart';
import 'package:alpha_todo/core/widgets/app_logo.dart';
import 'package:alpha_todo/features/notifications/application/notifications_providers.dart';
import 'package:alpha_todo/features/home/presentation/widgets/coffee_illustration.dart';
import 'package:alpha_todo/features/settings/presentation/settings_screen.dart';
import 'package:alpha_todo/features/navigation/presentation/app_sidebar.dart';
import 'package:alpha_todo/features/team/application/team_providers.dart';
import 'package:alpha_todo/features/tasks/presentation/widgets/quick_add_field.dart';
import 'package:alpha_todo/features/tasks/presentation/widgets/task_editor_sheet.dart';
import 'package:alpha_todo/features/projects/presentation/widgets/project_breadcrumb.dart';
import 'package:alpha_todo/features/tasks/presentation/widgets/task_location_picker.dart';
import 'package:alpha_todo/features/projects/presentation/widgets/project_view.dart';
import 'package:alpha_todo/features/auth/presentation/widgets/auth_layout.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
// A jegyzet szerkesztő a régi material témát olvassa.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as fm;
import 'package:firebase_kit/firebase_kit.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_test/flutter_test.dart';
import 'package:alpha_todo/features/tasks/application/attachments.dart';
import 'package:alpha_todo/features/tasks/data/attachment_store.dart';
import 'package:alpha_todo/features/subscription/domain/tier.dart';
import 'package:alpha_todo/features/tasks/presentation/widgets/attachments_section.dart';
import 'package:alpha_todo/features/update/application/required_update.dart';
import 'package:alpha_todo/features/notes/application/note_lock_providers.dart';
import 'package:alpha_todo/features/notes/domain/note_lock.dart';
import 'package:alpha_todo/core/crypto/note_crypto.dart';

import 'dart:convert';

import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:alpha_todo/core/widgets/empty_state.dart';
import 'package:alpha_todo/core/widgets/symbol_icon.dart';
import 'package:alpha_todo/features/tasks/presentation/widgets/task_tile.dart';
import 'package:alpha_todo/features/projects/presentation/widgets/project_row.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _user = AuthUser(
  uid: 'u1',
  email: 'teszt@example.com',
  displayName: 'Teszt Elek',
  emailVerified: true,
);

/// A profil oldal csak műveletekhez használja; a tesztben nincs Firebase.
class _FakeAuthService implements AuthService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<FakeFirebaseFirestore> _seed() async {
  final db = FakeFirebaseFirestore();
  final now = DateTime.now();
  await db.collection('projects').doc('p1').set({
    'ownerId': 'u1',
    'members': ['u1'],
    'name': 'Otthon',
    'colorValue': 0xFF22A06B,
    'iconKey': 'home',
    'archived': false,
    'createdAt': now,
  });
  await db.collection('notes').doc('n1').set({
    'projectId': 'p1',
    'access': ['u1'],
    'title': 'Bevásárlás',
    'content': '[{"insert":"Tej, kenyér\\n"}]',
    'preview': 'Tej, kenyér',
    'createdAt': now,
  });
  Future<void> task(
    String id,
    String title, {
    bool done = false,
    String projectId = 'p1',
    List<String> tags = const [],
    String notes = '',
    bool urgent = false,
  }) => db.collection('tasks').doc(id).set({
    'projectId': projectId,
    'access': ['u1'],
    'title': title,
    'isDone': done,
    'completedAt': done ? now : null,
    'notes': notes,
    'isUrgent': urgent,
    'tags': tags,
    'subtasks': <Map<String, dynamic>>[],
    'createdAt': now,
  });
  await task('t1', 'Tej', tags: ['bolt', 'reggeli']);
  await task(
    't2',
    'Kenyér',
    tags: ['bolt'],
    notes: 'teljes kiőrlésű',
    urgent: true,
  );
  await task('t3', 'Alma', done: true, tags: ['bolt']);
  await task('t4', 'Fűnyírás', tags: ['kert']);
  await task('t5', 'Postára menni', projectId: '');
  return db;
}

/// A feladat adatlapjának mentése. A Mentés gomb csak módosítás után (a
/// következő képkockán) aktív, és széles képernyőn az adatlap tetején van,
/// ezért előbb láthatóvá görgetjük.
Future<void> _saveTask(WidgetTester tester) async {
  await tester.pump();
  final save = find.byKey(const Key('taskSave'));
  await tester.ensureVisible(save);
  await tester.pumpAndSettle();
  await tester.tap(save);
}

Future<ProviderContainer> _pumpApp(
  WidgetTester tester,
  FakeFirebaseFirestore db, {
  Locale locale = const Locale('hu'),
  Size size = const Size(1280, 800),
  List overrides = const [],
  _FakeKeyStore? keyStore,
  _FakeResetService? resetService,
  _FakeBiometrics? biometrics,
  bool startAtHome = true,
}) async {
  final keys = keyStore ?? _FakeKeyStore();
  final resets = resetService ?? _FakeResetService();
  final bio = biometrics ?? _FakeBiometrics();
  await initializeDateFormatting();
  tester.platformDispatcher.localesTestValue = [locale];
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  SharedPreferences.setMockInitialValues({});
  PackageInfo.setMockInitialValues(
    appName: 'Plotlane',
    packageName: 'com.godanytamas.alphaToDo',
    version: '1.0.0',
    buildNumber: '1',
    buildSignature: '',
  );
  final prefs = await SharedPreferences.getInstance();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authStateProvider.overrideWith((ref) => Stream.value(_user)),
        sharedPreferencesProvider.overrideWithValue(prefs),
        authServiceProvider.overrideWithValue(_FakeAuthService()),
        // Tesztben nincs Firebase Messaging.
        pushEnabledProvider.overrideWithValue(false),
        userStoreProvider.overrideWithValue(
          UserScopedStore(uid: 'u1', firestore: db),
        ),
        noteKeyStoreProvider.overrideWithValue(keys),
        biometricGateProvider.overrideWithValue(bio),
        noteResetServiceProvider.overrideWithValue(resets),
        ...overrides,
      ],
      child: const TodoApp(),
    ),
  );
  await tester.pumpAndSettle();
  final container = ProviderScope.containerOf(
    tester.element(find.byType(TodoApp)),
  );
  // A nyitóoldal a projektek listája; a régi tesztek az összesítőről
  // (a menüből már nem elérhető /home oldalról) indulnak.
  if (startAtHome) {
    container.read(appRouterProvider).go(AppRoutes.home);
    await tester.pumpAndSettle();
  }
  return container;
}

void main() {
  // Tesztben kevés PBKDF2 kör, hogy gyors legyen.
  setUpAll(() => NoteCrypto.iterations = 1000);
  // Az adatlap „honnan nyitották” állapota globális: tesztenként tiszta.
  setUp(() => taskReturnTo = null);

  testWidgets('oldalmenü: projektek, projekt menü, vissza a projektekhez', (
    tester,
  ) async {
    final db = await _seed();
    await _pumpApp(tester, db, startAtHome: false);
    Finder inSidebar(Finder f) =>
        find.descendant(of: find.byType(AppSidebar), matching: f);

    // Nincs projekt kiválasztva: a projektek a menüben és a tartalomban is.
    expect(find.byKey(const Key('projectList')), findsOneWidget);
    expect(inSidebar(find.text('PROJEKTEK')), findsOneWidget);
    expect(find.byKey(const Key('navNewProject')), findsOneWidget);
    expect(find.byKey(const Key('navProject-p1')), findsOneWidget);
    // Fix menüpontok; az összesítő, a nemrég lezárt és a globális roadmap
    // nincs a menüben.
    expect(inSidebar(find.text('Keresés')), findsOneWidget);
    expect(inSidebar(find.text('Értesítések')), findsOneWidget);
    expect(inSidebar(find.text('Időkimutatás')), findsOneWidget);
    expect(inSidebar(find.text('Összesítő')), findsNothing);
    expect(inSidebar(find.text('Nemrég lezárt')), findsNothing);
    expect(inSidebar(find.text('Roadmap')), findsNothing);

    // Projekt kiválasztva: az összefoglaló, a menüben a projekt oldalai.
    await tester.tap(find.byKey(const Key('navProject-p1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('projectSummary')), findsOneWidget);
    expect(find.byKey(const Key('navProjectBack')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('navProjectName'))).data,
      'Otthon',
    );
    for (final s in ProjectSection.values) {
      expect(find.byKey(Key('navSection-${s.name}')), findsOneWidget);
    }
    // A PROJEKTEK cím marad, de új projekt gomb nélkül.
    expect(inSidebar(find.text('PROJEKTEK')), findsOneWidget);
    expect(find.byKey(const Key('navNewProject')), findsNothing);
    // A projekt címkéi gyűjtőként.
    expect(find.byKey(const Key('sidebarTagCloud')), findsOneWidget);

    await tester.tap(find.byKey(const Key('navSection-notes')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('noteRow-n1')), findsOneWidget);

    // Vissza: újra a projektek.
    await tester.tap(find.byKey(const Key('navProjectBack')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('projectList')), findsOneWidget);
    expect(find.byKey(const Key('navProject-p1')), findsOneWidget);

    // Alul a bejelentkezett felhasználó (ikon + név) nyitja a beállításokat.
    final user = find.byKey(const Key('navUser'));
    expect(
      find.descendant(of: user, matching: find.text('Teszt Elek')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: user,
        matching: find.byIcon(Icons.account_circle_outlined),
      ),
      findsOneWidget,
    );
    expect(find.text('Beállítások'), findsNothing);
  });

  testWidgets(
    'projekt címkéje: a feladatok szűrve, újra kattintva nincs szűrés',
    (tester) async {
      final db = await _seed();
      final container = await _pumpApp(tester, db);
      container.read(appRouterProvider).go(AppRoutes.project('p1'));
      await tester.pumpAndSettle();
      final kert = find.descendant(
        of: find.byKey(const Key('sidebarTagCloud')),
        matching: find.text('#kert'),
      );
      await tester.tap(kert);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('projectTagFilter')), findsOneWidget);
      expect(find.text('Fűnyírás'), findsOneWidget);
      expect(find.text('Tej'), findsNothing);
      await tester.tap(kert);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('projectTagFilter')), findsNothing);
      expect(find.text('Tej'), findsOneWidget);
    },
  );

  testWidgets('projekt feladatai: a nemrég lezártak külön fülön', (
    tester,
  ) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db);
    container
        .read(appRouterProvider)
        .go(AppRoutes.projectSection('p1', ProjectSection.tasks));
    await tester.pumpAndSettle();
    expect(find.text('Tej'), findsOneWidget);
    expect(find.text('Alma'), findsNothing);
    await tester.tap(find.byKey(const Key('projectRecentlyDoneTab')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('projectRecentlyDone')), findsOneWidget);
    expect(find.text('Alma'), findsOneWidget);
    expect(find.text('Tej'), findsNothing);
  });

  testWidgets('desktopon a beállítások almenüként nyílnak, az első nyitva', (
    tester,
  ) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db);

    await tester.tap(find.byKey(const Key('navUser')));
    await tester.pumpAndSettle();
    // Almenü + a megnyitott Profilom oldal címe.
    expect(find.text('Profilom'), findsNWidgets(2));
    expect(find.text('Megjelenés'), findsOneWidget);
    expect(find.text('teszt@example.com'), findsWidgets);
    // A Névjegy az utolsó menüpont.
    expect(
      tester.getTopLeft(find.text('Névjegy')).dy,
      greaterThan(tester.getTopLeft(find.text('Megjelenés')).dy),
    );

    await tester.tap(find.text('Megjelenés'));
    await tester.pumpAndSettle();
    expect(find.text('Profilom'), findsOneWidget);
    expect(container.read(themeModeProvider), ThemeMode.system);
    await tester.tap(find.text('Sötét'));
    await tester.pumpAndSettle();
    expect(container.read(themeModeProvider), ThemeMode.dark);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    final prefs = container.read(sharedPreferencesProvider);
    expect(prefs.getString('themeMode'), 'dark');

    await tester.tap(find.text('Névjegy'));
    await tester.pumpAndSettle();
    expect(find.text('Verzió: 1.0.0 (1)'), findsOneWidget);
  });

  testWidgets('telefonon a beállítások listából nyílnak, vissza gombbal', (
    tester,
  ) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db, size: const Size(400, 800));
    container.read(appRouterProvider).go(AppRoutes.settings);
    await tester.pumpAndSettle();
    expect(find.text('teszt@example.com'), findsNothing);
    await tester.tap(find.text('Profilom'));
    await tester.pumpAndSettle();
    expect(find.text('teszt@example.com'), findsWidgets);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Névjegy'), findsOneWidget);
    expect(find.text('teszt@example.com'), findsNothing);
  });

  testWidgets('összesítő: keresztnév, gyors lista', (tester) async {
    final db = await _seed();
    await _pumpApp(tester, db);
    // Magyarul a vezetéknév áll elöl: „Teszt Elek” → Elek.
    expect(find.textContaining(', Elek!'), findsOneWidget);
    expect(find.text('Gyors lista'), findsOneWidget);
    expect(find.text('Postára menni'), findsOneWidget);
  });

  testWidgets('projekt összefoglaló: számok, feladatok, jegyzetek', (
    tester,
  ) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('projectSummary')), findsOneWidget);
    expect(find.text('Legutóbbi jegyzetek'), findsOneWidget);
    expect(find.text('Bevásárlás'), findsOneWidget);
    expect(find.text('Fűnyírás'), findsOneWidget);
    expect(find.text('Tej'), findsOneWidget);
    // A lezárt feladat nincs a következők között.
    expect(find.text('Alma'), findsNothing);
    await tester.tap(find.byKey(const Key('summaryAllTasks')));
    await tester.pumpAndSettle();
    expect(
      container
          .read(appRouterProvider)
          .routerDelegate
          .currentConfiguration
          .uri
          .path,
      '/project/p1/tasks',
    );
    // Nincs gyors hozzáadás a projektben, csak a „+” gomb.
    expect(find.byType(QuickAddField), findsNothing);
  });

  testWidgets('r78: menü jelvények, jegyzet dátuma, korona, üres lista', (
    tester,
  ) async {
    final db = await _seed();
    await db.doc('subscriptions/u1').set({'tier': 'pro'});
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();
    // A jegyzetek száma jelvényben (a nem archiváltak).
    final notes = find.byKey(const Key('navBadge-notes-p1'));
    expect(notes, findsOneWidget);
    expect(
      find.descendant(of: notes, matching: find.text('1')),
      findsOneWidget,
    );
    // Nincs release: nincs jelvény.
    expect(find.byKey(const Key('navBadge-releases-p1')), findsNothing);
    // Az összefoglalóban a jegyzet dátuma a cím alatt.
    expect(
      find.descendant(
        of: find.byKey(const Key('noteRow-n1')),
        matching: find.textContaining('Utoljára frissítve:'),
      ),
      findsOneWidget,
    );
    // Pro: korona a jelvényben.
    expect(find.byKey(const Key('navTierCrown')), findsOneWidget);
    // Release-ek: a tervezett és folyamatban lévők száma.
    for (final (id, status) in [('r1', 'planned'), ('r2', 'released')]) {
      await db.collection('releases').doc(id).set({
        'projectId': 'p1',
        'access': ['u1'],
        'name': id,
        'status': status,
      });
    }
    await tester.pumpAndSettle();
    for (final k in ['releases', 'roadmap']) {
      final b = find.byKey(Key('navBadge-$k-p1'));
      expect(b, findsOneWidget, reason: k);
      expect(find.descendant(of: b, matching: find.text('1')), findsOneWidget);
    }
    // Üres lista: középre zárt szürke szöveg.
    await db.collection('notes').doc('n1').update({'archived': true});
    container
        .read(appRouterProvider)
        .go(AppRoutes.projectSection('p1', ProjectSection.notes));
    await tester.pumpAndSettle();
    final empty = find.widgetWithText(EmptyListText, 'Még nincs jegyzet.');
    final emptyText = find.descendant(of: empty, matching: find.byType(Text));
    expect(tester.widget<Text>(emptyText).textAlign, TextAlign.center);
    expect(find.byKey(const Key('navBadge-notes-p1')), findsNothing);
  });

  testWidgets('feltöltött logó a projektlistában', (tester) async {
    final db = await _seed();
    const svg =
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 4 4">'
        '<rect width="4" height="4" fill="#0a0"/></svg>';
    await db.doc('projects/p1').update({
      'iconKey': 'data:image/svg+xml;base64,${base64Encode(utf8.encode(svg))}',
    });
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go(AppRoutes.projects);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('projectRowIcon-p1')),
        matching: find.byType(SvgPicture),
      ),
      findsOneWidget,
    );
  });

  testWidgets('projekt saját színnel (hex) és a Mégse gomb magassága', (
    tester,
  ) async {
    final db = await _seed();
    await _pumpApp(tester, db);
    await tester.tap(find.byKey(const Key('navNewProject')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('projectIconUpload')), findsOneWidget);
    final cancel = find.widgetWithText(OutlinedButton, 'Mégse');
    final save = find.widgetWithText(FilledButton, 'Mentés');
    expect(tester.getSize(cancel).height, tester.getSize(save).height);
    await tester.tap(find.byKey(const Key('projectColorCustom')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('colorPickerHex')), '#123456');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('projectColorCustomDot')), findsOneWidget);
    await tester.enterText(
      find
          .descendant(
            of: find.byKey(const Key('projectEditorForm')),
            matching: find.byType(TextField),
          )
          .first,
      'Színes',
    );
    await tester.tap(save);
    await tester.pumpAndSettle();
    final docs = await db
        .collection('projects')
        .where('name', isEqualTo: 'Színes')
        .get();
    expect(docs.docs.single.data()['colorValue'], 0xFF123456);
  });

  testWidgets('r80: összefoglaló lezártak, új projekt gomb, board szűrők', (
    tester,
  ) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db);
    final router = container.read(appRouterProvider);
    String path() => router.routerDelegate.currentConfiguration.uri.path;

    // A projektek listáján nincs FAB: az „Új projekt” a lista fölött jobbra.
    router.go(AppRoutes.projects);
    await tester.pumpAndSettle();
    expect(find.byType(FloatingActionButton), findsNothing);
    final newBtn = find.byKey(const Key('projectsNew'));
    expect(newBtn, findsOneWidget);
    expect(
      tester.getTopRight(newBtn).dx,
      moreOrLessEquals(
        tester.getTopRight(find.byType(ProjectRow).first).dx,
        epsilon: 1,
      ),
    );

    // Összefoglaló: a lezártak csempe a Nemrég lezárt fület nyitja.
    router.go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();
    expect(find.byType(SymbolIcon), findsWidgets);
    await tester.tap(find.byKey(const Key('summaryDone')));
    await tester.pumpAndSettle();
    expect(path(), '/project/p1/tasks');
    expect(
      tester
          .widget<ChoiceChip>(find.byKey(const Key('projectRecentlyDoneTab')))
          .selected,
      isTrue,
    );
    expect(find.text('Alma'), findsOneWidget);
    // A nyitottak csempe a Nyitott fület.
    router.go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('summaryOpen')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<ChoiceChip>(find.byKey(const Key('projectOpenTab')))
          .selected,
      isTrue,
    );

    // Board: sürgős szűrő.
    router.go(AppRoutes.projectSection('p1', ProjectSection.board));
    await tester.pumpAndSettle();
    expect(find.text('Tej'), findsOneWidget);
    await tester.tap(find.byKey(const Key('boardFilterUrgent')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MenuItemButton, 'Sürgős'));
    await tester.pumpAndSettle();
    expect(find.text('Tej'), findsNothing);
    expect(find.text('Kenyér'), findsOneWidget);
    // Törlés: újra minden.
    await tester.tap(find.byKey(const Key('boardFilterClear')));
    await tester.pumpAndSettle();
    expect(find.text('Tej'), findsOneWidget);
    // Címke szűrő.
    await tester.tap(find.byKey(const Key('boardFilterTags')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxMenuButton, 'kert'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Fűnyírás'), findsOneWidget);
    expect(find.text('Tej'), findsNothing);
    // Határidő: mai és lejárt (nincs ilyen feladat a kert címkével).
    await tester.tap(find.byKey(const Key('boardFilterDue')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MenuItemButton, 'Mai és lejárt'));
    await tester.pumpAndSettle();
    expect(find.text('Fűnyírás'), findsNothing);
  });

  testWidgets('jegyzetlisták fejléc nélkül, a dátumok a cím alatt', (
    tester,
  ) async {
    final db = await _seed();
    await db.collection('notes').doc('n2').set({
      'projectId': 'p1',
      'access': ['u1'],
      'title': 'Régi',
      'content': '[]',
      'archived': true,
      'archivedAt': DateTime.now(),
      'createdAt': DateTime.now(),
    });
    final container = await _pumpApp(tester, db);
    final router = container.read(appRouterProvider);
    router.go(AppRoutes.projectSection('p1', ProjectSection.notes));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('noteListHeader')), findsNothing);
    expect(find.text('Jegyzet'), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const Key('noteRow-n1')),
        matching: find.textContaining('Utoljára frissítve:'),
      ),
      findsOneWidget,
    );
    router.go('/project/p1/notes/archived');
    await tester.pumpAndSettle();
    final row = find.byKey(const Key('archivedNote-n2'));
    expect(row, findsOneWidget);
    expect(
      find.descendant(of: row, matching: find.textContaining('Archiválva')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: row,
        matching: find.textContaining('Utoljára frissítve:'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('angol nyelv', (tester) async {
    final db = await _seed();
    await _pumpApp(tester, db, locale: const Locale('en'));
    expect(find.text('Search'), findsOneWidget);
    expect(find.text('PROJECTS'), findsOneWidget);
    expect(find.text('Teszt Elek'), findsOneWidget);
    expect(find.text('Quick list'), findsOneWidget);
    // Üres szekció (nincs mai feladat) nem jelenik meg.
    expect(find.text("Today's tasks"), findsNothing);
  });

  testWidgets(
    'kipipált feladat a helyén marad, a lista elhagyása után a lezártak közé kerül',
    (tester) async {
      final db = await _seed();
      final container = await _pumpApp(tester, db);
      final router = container.read(appRouterProvider);

      final tasks = AppRoutes.projectSection('p1', ProjectSection.tasks);
      router.go(tasks);
      await tester.pumpAndSettle();
      expect(find.text('Tej'), findsOneWidget);
      expect(find.text('Kenyér'), findsOneWidget);
      expect(
        find.text('Alma'),
        findsNothing,
        reason: 'a lezártak a Nemrég lezárt fülön',
      );

      // Kipipáljuk a „Tej”-et: a listában marad.
      final tejTile = find.ancestor(
        of: find.text('Tej'),
        matching: find.byType(Card),
      );
      await tester.tap(
        find.descendant(of: tejTile, matching: find.byType(Checkbox)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Tej'), findsOneWidget);

      // Másik képernyőre megyünk, majd vissza: már a lezártak között van.
      router.go(AppRoutes.home);
      await tester.pumpAndSettle();
      router.go(tasks);
      await tester.pumpAndSettle();
      expect(find.text('Tej'), findsNothing);

      // A Nemrég lezárt fülön látszanak az elvégzett feladatok.
      await tester.tap(find.byKey(const Key('projectRecentlyDoneTab')));
      await tester.pumpAndSettle();
      expect(find.text('Tej'), findsOneWidget);
      expect(find.text('Alma'), findsOneWidget);
    },
  );

  testWidgets('telefonon az oldalmenü fiókként nyílik', (tester) async {
    final db = await _seed();
    await _pumpApp(tester, db, size: const Size(400, 800));
    expect(find.text('PROJEKTEK'), findsNothing);
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.text('PROJEKTEK'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AppSidebar),
        matching: find.text('Otthon'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Bevásárlás'), findsOneWidget);
  });

  testWidgets('a fejlécek egy szintben vannak a menü logójával', (
    tester,
  ) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db);
    final router = container.read(appRouterProvider);
    double centerY(Finder f) => tester.getCenter(f).dy;
    final logo = centerY(find.byType(AppLogo).first);

    router.go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();
    Finder inAppBar(String text) =>
        find.descendant(of: find.byType(AppBar), matching: find.text(text));
    expect(centerY(inAppBar('Otthon')), closeTo(logo, 1));

    router.go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();
    expect(centerY(find.byKey(const Key('dailyGoal'))), closeTo(logo, 1));

    router.go(AppRoutes.settings);
    await tester.pumpAndSettle();
    expect(centerY(find.text('Beállítások').last), closeTo(logo, 1));
    expect(centerY(inAppBar('Profilom')), closeTo(logo, 1));
  });

  testWidgets('napi cél számláló: ma elvégzett / 5', (tester) async {
    final db = await _seed();
    await _pumpApp(tester, db);
    expect(find.text('1/5'), findsOneWidget);
  });

  testWidgets('a főoldalon nincs gyors feladat mező', (tester) async {
    final db = await _seed();
    await _pumpApp(tester, db);
    expect(find.byType(QuickAddField), findsNothing);
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });

  testWidgets('feladatsor: a címkék külön szürke lapkákon', (tester) async {
    final db = await _seed();
    await db.collection('tasks').doc('tg').set({
      'access': ['u1'],
      'projectId': '',
      'listId': '',
      'title': 'Címkés',
      'isDone': false,
      'priority': 'none',
      'tags': ['bolt', 'hétvége'],
      'subtasks': <Map<String, dynamic>>[],
    });
    await _pumpApp(tester, db);
    await tester.pumpAndSettle();
    for (final name in ['bolt', 'hétvége']) {
      final tile = find.ancestor(
        of: find.text('Címkés'),
        matching: find.byType(TaskTile),
      );
      final tag = find.descendant(
        of: tile,
        matching: find.byKey(Key('taskTileTag-$name')),
      );
      expect(tag, findsOneWidget);
      final text = find.descendant(of: tag, matching: find.text(name));
      expect(
        tester.widget<Text>(text).style?.color,
        Theme.of(tester.element(text)).colorScheme.onSurfaceVariant,
      );
    }
  });

  testWidgets(
    'projektbeállítások: meghívás gomb a lista felett, párbeszédablak',
    (tester) async {
      final db = await _seed();
      await db.doc('subscriptions/u1').set({
        'tier': 'pro',
        'tierUntil': DateTime.now().add(const Duration(days: 30)),
      });
      final container = await _pumpApp(tester, db);
      container.read(appRouterProvider).go(AppRoutes.projectSettings('p1'));
      await tester.pumpAndSettle();
      final button = find.byKey(const Key('projectInviteButton'));
      await tester.ensureVisible(button);
      expect(find.text('Felhasználó meghívása'), findsOneWidget);
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('textInputEmail')), 'rossz');
      await tester.tap(find.byKey(const Key('textInputConfirm')));
      await tester.pumpAndSettle();
      // Hibás cím: a párbeszédablak nyitva marad, hibaüzenettel.
      expect(find.byKey(const Key('textInputEmail')), findsOneWidget);
      expect(find.text('Érvénytelen email-cím.'), findsOneWidget);
    },
  );

  testWidgets('keresés: cím, leírás, ékezet nélkül is', (tester) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go(AppRoutes.searchPath);
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('searchField')), 'funy');
    await tester.pumpAndSettle();
    expect(find.text('Fűnyírás'), findsOneWidget);
    expect(find.text('Feladatok (1)'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('searchField')), 'kiőrlésű');
    await tester.pumpAndSettle();
    expect(find.text('Kenyér'), findsOneWidget);
  });

  testWidgets(
    'keresés: feladatok és jegyzetek szekciókban, további találatok',
    (tester) async {
      final db = await _seed();
      for (var i = 1; i <= 6; i++) {
        await db.collection('tasks').doc('k$i').set({
          'projectId': 'p1',
          'access': ['u1'],
          'title': 'Kenyér $i',
          'isDone': false,
          'createdAt': DateTime.now(),
        });
      }
      await db.collection('notes').doc('n2').set({
        'projectId': 'p1',
        'access': ['u1'],
        'title': 'Régi recept',
        'content': '[{"insert":"rozsos kenyér\\n"}]',
        'archived': true,
        'createdAt': DateTime.now(),
      });
      final container = await _pumpApp(
        tester,
        db,
        size: const Size(1280, 1600),
      );
      final router = container.read(appRouterProvider);
      router.go(AppRoutes.searchPath);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('searchField')), 'kenyer');
      await tester.pumpAndSettle();

      // Mindkét szekcióban van találat: szekciónként legfeljebb 5.
      expect(find.text('Feladatok (7)'), findsOneWidget);
      expect(find.text('Jegyzetek (2)'), findsOneWidget);
      expect(find.byType(TaskTile), findsNWidgets(5));
      expect(find.byKey(const Key('searchMore-tasks')), findsOneWidget);
      expect(find.byKey(const Key('searchMore-notes')), findsNothing);
      // A jegyzet a tartalma alapján is találat; az archivált jelölve.
      expect(find.byKey(const Key('noteRow-n1')), findsOneWidget);
      expect(find.byKey(const Key('noteArchivedBadge-n2')), findsOneWidget);
      expect(find.byKey(const Key('noteArchivedBadge-n1')), findsNothing);
      expect(find.textContaining('Utoljára frissítve:'), findsNWidgets(2));

      // További találatok: csak a feladatok, mind.
      await tester.tap(find.byKey(const Key('searchMore-tasks')));
      await tester.pumpAndSettle();
      expect(
        router.routerDelegate.currentConfiguration.uri.queryParameters['type'],
        'tasks',
      );
      expect(find.byType(TaskTile), findsNWidgets(7));
      expect(find.text('Jegyzetek (2)'), findsNothing);
      expect(find.byType(TextField).first, findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('searchField')))
            .controller!
            .text,
        'kenyer',
      );

      // Vissza az összesített listához.
      await tester.tap(find.byKey(const Key('searchBack')));
      await tester.pumpAndSettle();
      expect(find.text('Jegyzetek (2)'), findsOneWidget);
      expect(find.byType(TaskTile), findsNWidgets(5));

      // Ha csak az egyik szekcióban van találat, nincs korlát.
      await tester.enterText(find.byKey(const Key('searchField')), 'kenyer ');
      await tester.tap(find.byKey(const Key('filterType')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(CheckboxMenuButton, 'Feladat'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.text('Jegyzetek (2)'), findsNothing);
      expect(find.byType(TaskTile), findsNWidgets(7));
      expect(find.byKey(const Key('searchMore-tasks')), findsNothing);
    },
  );

  testWidgets('a szűrők törlése gomb nem tolja el a szűrők sorát', (
    tester,
  ) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go(AppRoutes.searchPath);
    await tester.pumpAndSettle();
    final row = find.byKey(const Key('searchFilters'));
    final before = tester.getRect(row);
    final chip = tester.getSize(find.byKey(const Key('filterStatus')));
    await tester.tap(find.byKey(const Key('filterUrgent')));
    await tester.pumpAndSettle();
    final clear = find.byKey(const Key('searchClearFilters'));
    expect(clear, findsOneWidget);
    expect(tester.getRect(row), before);
    expect(tester.getSize(clear).height, chip.height);
    expect(
      tester.getSize(find.byKey(const Key('filterUrgent'))).height,
      chip.height,
    );
  });

  testWidgets('címkére szűrt keresés', (tester) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go(AppRoutes.search(tag: 'bolt'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('filterTags')),
        matching: find.text('bolt'),
      ),
      findsOneWidget,
    );
    // Alapból a nyitott feladatok: Tej, Kenyér (az Alma kész).
    expect(find.text('Feladatok (2)'), findsOneWidget);
    expect(find.text('Alma'), findsNothing);
    // Desktopon lenyíló menü; az állapotból egyszerre egy választható.
    await tester.tap(find.byKey(const Key('filterStatus')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MenuItemButton, 'Mind'));
    await tester.pumpAndSettle();
    expect(find.text('Feladatok (3)'), findsOneWidget);
    expect(find.text('Alma'), findsOneWidget);

    // Projektből egyszerre több is választható.
    await tester.ensureVisible(find.byKey(const Key('filterProjects')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filterProjects')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxMenuButton, 'Gyors lista'));
    await tester.pumpAndSettle();
    expect(
      find.text('Nincs a feltételeknek megfelelő feladat.'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(CheckboxMenuButton, 'Otthon'));
    await tester.pumpAndSettle();
    expect(find.text('Feladatok (3)'), findsOneWidget);
  });

  testWidgets('telefonon a szűrő alulról felúszó panel', (tester) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db, size: const Size(400, 800));
    container.read(appRouterProvider).go(AppRoutes.searchPath);
    await tester.pumpAndSettle();
    // A szűrők egy sorban vannak, vízszintesen görgethetők.
    final filters = tester.widget<SingleChildScrollView>(
      find.byKey(const Key('searchFilters')),
    );
    expect(filters.scrollDirection, Axis.horizontal);
    await tester.ensureVisible(find.byKey(const Key('filterTags')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filterTags')));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    await tester.tap(find.text('bolt'));
    await tester.tap(find.text('reggeli'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kész'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Címkék: 2'), findsOneWidget);
    // A címkék között VAGY kapcsolat: a „bolt” vagy „reggeli” címkések.
    expect(find.text('Tej'), findsOneWidget);
    expect(find.text('Kenyér'), findsOneWidget);
    expect(find.text('Fűnyírás'), findsNothing);

    // Sürgős: egyetlen kapcsoló gomb (nincs panel).
    await tester.ensureVisible(find.byKey(const Key('filterUrgent')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filterUrgent')));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Tej'), findsNothing);
    expect(find.text('Kenyér'), findsOneWidget);
  });

  testWidgets('jegyzet teljes képernyőn nyílik, morzsamenü fejléc', (
    tester,
  ) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db);
    final router = container.read(appRouterProvider);
    router.go(AppRoutes.projectSection('p1', ProjectSection.notes));
    await tester.pumpAndSettle();
    expect(find.text('Jegyzetek'), findsWidgets);
    // A listában csak a cím látszik, szövegrészlet nem.
    expect(find.text('Tej, kenyér'), findsNothing);
    // Új feladat a jegyzetek oldaláról is.
    expect(find.byType(FloatingActionButton), findsOneWidget);

    await tester.tap(find.text('Bevásárlás'));
    await tester.pumpAndSettle();
    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      '/project/p1/note/n1',
    );
    expect(find.byKey(const Key('noteEditor')), findsOneWidget);
    expect(find.text('Fűnyírás'), findsNothing);
    Finder inAppBar(String text) =>
        find.descendant(of: find.byType(AppBar), matching: find.text(text));
    expect(inAppBar('Otthon'), findsOneWidget);
    expect(inAppBar('Bevásárlás'), findsOneWidget);
    final back = find.byKey(const Key('breadcrumbBack'));
    expect(
      tester.getCenter(back).dx,
      lessThan(tester.getCenter(inAppBar('Otthon')).dx),
    );

    // Írás: automatikusan mentődik.
    final editing = tester
        .widget<quill.QuillEditor>(find.byKey(const Key('noteEditor')))
        .controller;
    editing.document.insert(0, 'Alma ');
    await tester.pump(const Duration(seconds: 1));
    final raw = (await db.doc('notes/n1').get()).data()!;
    expect(raw['preview'], contains('Alma'));
    // A mentés (új élő korszak) után is ugyanaz a szerkesztő marad: nem
    // tölt újra, nem tűnik el.
    await tester.pump(const Duration(seconds: 1));
    expect(
      tester
          .widget<quill.QuillEditor>(find.byKey(const Key('noteEditor')))
          .controller,
      same(editing),
    );
    // A fejlécben, a cím után a szinkron állapot: pipa korongban.
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byKey(const ValueKey('noteSynced')),
      ),
      findsOneWidget,
    );

    // Jelölőlistában a Shift+Enter új sort kezd, de nem új pontot.
    final ctrl = tester
        .widget<quill.QuillEditor>(find.byKey(const Key('noteEditor')))
        .controller;
    ctrl.formatText(0, 1, quill.Attribute.unchecked);
    await tester.tap(find.byKey(const Key('noteEditor')));
    await tester.pump();
    ctrl.updateSelection(
      const TextSelection.collapsed(offset: 4),
      quill.ChangeSource.local,
    );
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();
    final lines = ctrl.document.root.children.first;
    expect(lines.toPlainText(), startsWith('Alma\u2028 '));
    expect(
      ctrl.document.toDelta().toList().where(
        (op) => op.attributes?['list'] == 'unchecked',
      ),
      hasLength(1),
    );
    await tester.pump(const Duration(seconds: 1));

    // Vissza a jegyzetlistára.
    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('noteRow-n1')), findsOneWidget);
  });

  testWidgets('üres összesítő: kávéscsésze', (tester) async {
    await _pumpApp(tester, FakeFirebaseFirestore());
    expect(find.byType(CoffeeIllustration), findsOneWidget);
    expect(find.text('Tarts egy kávészünetet!'), findsOneWidget);
    expect(find.text('Gyors lista'), findsNothing);
    // Üresen nem görgethető, és a köszönés a fejlécben, a számlálóval egy sorban.
    final scrollable = tester.state<ScrollableState>(
      find.byType(Scrollable).first,
    );
    expect(scrollable.position.maxScrollExtent, 0);
    final greeting = find.descendant(
      of: find.byType(AppBar),
      matching: find.textContaining('!'),
    );
    expect(greeting, findsOneWidget);
    // A napi cél jelző a jobb felső sarokban, a köszönés sorában.
    expect(
      tester.getCenter(greeting).dy,
      closeTo(tester.getCenter(find.byKey(const Key('dailyGoal'))).dy, 4),
    );
    expect(tester.getTopLeft(find.byKey(const Key('dailyGoal'))).dy, 12);
  });

  testWidgets('nyelvválasztás a beállításokban', (tester) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go(SettingsSection.appearance.route);
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Appearance'), findsWidgets);
    expect(container.read(sharedPreferencesProvider).getString('locale'), 'en');
    await tester.tap(find.text('System language'));
    await tester.pumpAndSettle();
    // A teszt rendszernyelve magyar.
    expect(find.text('Megjelenés'), findsWidgets);
  });

  testWidgets('összes címke oldala', (tester) async {
    final db = await _seed();
    for (var i = 0; i < 12; i++) {
      await db.collection('tasks').doc('x$i').set({
        'access': ['u1'],
        'projectId': '',
        'listId': '',
        'title': 'X$i',
        'isDone': false,
        'priority': 'none',
        'tags': ['c$i'],
        'subtasks': <Map<String, dynamic>>[],
      });
    }
    final container = await _pumpApp(tester, db);
    // Az összes címke oldala (a menüben már csak a projekt címkéi vannak).
    container.read(appRouterProvider).go(AppRoutes.tags);
    await tester.pumpAndSettle();
    expect(find.text('Összes címke'), findsOneWidget);
    expect(find.textContaining('c11'), findsWidgets);
  });

  testWidgets('megjegyzésre válasz: behúzva, a megjegyzés alatt', (
    tester,
  ) async {
    final db = await _seed();
    final now = DateTime.now();
    await db.doc('tasks/t1/comments/c1').set({
      'authorId': 'u1',
      'text': 'Első megjegyzés',
      'createdAt': now.subtract(const Duration(minutes: 5)),
    });
    await db.doc('tasks/t1/comments/c2').set({
      'authorId': 'u1',
      'text': 'Második megjegyzés',
      'createdAt': now.subtract(const Duration(minutes: 1)),
    });
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go(AppRoutes.task('t1'));
    await tester.pumpAndSettle();

    final reply = find.byKey(const Key('commentReply-c1'));
    await tester.ensureVisible(reply);
    await tester.pumpAndSettle();
    await tester.tap(reply);
    await tester.pumpAndSettle();
    final composer = find.byKey(const Key('replyComposer-c1'));
    expect(composer, findsOneWidget);
    // Mégse: bezárja a mezőt.
    await tester.ensureVisible(find.byKey(const Key('replyCancel')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('replyCancel')));
    await tester.pumpAndSettle();
    expect(composer, findsNothing);

    await tester.ensureVisible(reply);
    await tester.pumpAndSettle();
    await tester.tap(reply);
    await tester.pumpAndSettle();
    tester
        .widget<quill.QuillEditor>(find.byKey(const Key('replyField')))
        .controller
        .replaceText(
          0,
          0,
          'Ez egy válasz',
          const TextSelection.collapsed(offset: 13),
        );
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('replySend')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('replySend')));
    await tester.pumpAndSettle();
    expect(composer, findsNothing);

    final docs = (await db.collection('tasks/t1/comments').get()).docs;
    final saved = docs.singleWhere((d) => d.data()['parentId'] != null);
    expect(saved.data()['parentId'], 'c1');
    expect(saved.data()['text'], contains('Ez egy válasz'));

    // A válasz a c1 alatt, behúzva; a c2 (újabb) felül marad.
    final replies = find.byKey(const Key('commentReplies-c1'));
    final replyTile = find.byKey(Key('comment-${saved.id}'));
    expect(find.descendant(of: replies, matching: replyTile), findsOneWidget);
    final root = tester.getRect(find.byKey(const Key('comment-c1')));
    expect(tester.getRect(replyTile).left, greaterThan(root.left + 20));
    expect(tester.getRect(replyTile).top, greaterThanOrEqualTo(root.bottom));
    expect(
      tester.getRect(find.byKey(const Key('comment-c2'))).top,
      lessThan(root.top),
    );
    // Választ nem lehet kitűzni; a válaszra adott válasz is ide kerül.
    expect(find.byKey(Key('commentPin-${saved.id}')), findsNothing);
    await tester.ensureVisible(find.byKey(Key('commentReply-${saved.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('commentReply-${saved.id}')));
    await tester.pumpAndSettle();
    expect(composer, findsOneWidget);
  });

  testWidgets('hely választó: gyors listáról projektbe; projektből nem', (
    tester,
  ) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db);
    final router = container.read(appRouterProvider);
    // Projekthez rendelt feladatnál nincs hely választó.
    router.go(AppRoutes.task('t4'));
    await tester.pumpAndSettle();
    expect(find.byType(TaskLocationPicker), findsNothing);
    // A gyors listáról projektbe tehető.
    router.go(AppRoutes.task('t5'));
    await tester.pumpAndSettle();
    final picker = find.byType(TaskLocationPicker);
    await tester.scrollUntilVisible(
      picker,
      200,
      scrollable: _editorScrollable(),
    );
    await tester.tap(picker);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Otthon').last);
    await tester.pumpAndSettle();
    await _saveTask(tester);
    await tester.pumpAndSettle();
    final raw = (await db.doc('tasks/t5').get()).data()!;
    expect(raw['projectId'], 'p1');
  });

  testWidgets('sürgős feladatok külön szegmensben, elöl', (tester) async {
    final db = await _seed();
    await _pumpApp(tester, db);
    final urgent = tester.getTopLeft(find.text('Sürgős').first).dy;
    final quick = tester.getTopLeft(find.text('Gyors lista')).dy;
    expect(urgent, lessThan(quick));
    expect(find.text('Kenyér'), findsOneWidget);
  });

  testWidgets(
    'új feladat: csak cím és típus; adatlap: határidő, kész, törlés',
    (tester) async {
      final db = await _seed();
      final container = await _pumpApp(tester, db);
      container.read(appRouterProvider).go(AppRoutes.project('p1'));
      await tester.pumpAndSettle();

      // Új feladat: kis lap címmel és típussal, nincs kész és törlés gomb.
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      final sheet = find.byType(NewTaskSheet);
      expect(sheet, findsOneWidget);
      expect(find.byKey(const Key('taskComplete')), findsNothing);
      expect(find.byKey(const Key('taskDelete')), findsNothing);
      // Üres címmel hiba a mezőnél.
      await tester.tap(find.byKey(const Key('taskCreate')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('taskTitleField')))
            .decoration
            ?.errorText,
        isNotNull,
      );
      await tester.enterText(
        find.byKey(const Key('taskTitleField')),
        'Locsolás',
      );
      await tester.tap(find.byKey(const Key('taskType-bug')));
      await tester.tap(find.byKey(const Key('taskCreate')));
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      final created =
          (await db
                  .collection('tasks')
                  .where('title', isEqualTo: 'Locsolás')
                  .get())
              .docs
              .single
              .data();
      expect(created['projectId'], 'p1');
      expect(created['type'], 'bug');

      // Meglévő feladat adatlapja: Elvégezve gomb fent, törlés alul.
      await tester.tap(find.text('Fűnyírás'));
      await tester.pumpAndSettle();
      final editor = find.byType(TaskEditorSheet);
      Finder inEditor(Finder f) => find.descendant(of: editor, matching: f);
      expect(inEditor(find.byKey(const Key('taskComplete'))), findsOneWidget);

      // Holnap → csak a kiválasztott dátum látszik, x-re visszajönnek a
      // gombok.
      await tester.tap(inEditor(find.text('Holnap')));
      await tester.pumpAndSettle();
      expect(inEditor(find.text('Ma')), findsNothing);
      final dateChip = inEditor(find.byKey(const Key('dueDateChip')));
      expect(
        find.descendant(of: dateChip, matching: find.text('Holnap')),
        findsOneWidget,
      );
      await tester.tap(
        find.descendant(of: dateChip, matching: find.byIcon(Icons.clear)),
      );
      await tester.pumpAndSettle();
      expect(inEditor(find.text('Ma')), findsOneWidget);
      expect(inEditor(find.text('Holnap')), findsOneWidget);

      // Sürgős: a sor szövegére kattintva nem kapcsol, a kapcsolóra igen.
      await tester.tap(inEditor(find.text('Sürgős')));
      await tester.pump();
      expect(
        tester.widget<Switch>(find.byKey(const Key('urgentSwitch'))).value,
        isFalse,
      );
      await tester.tap(find.byKey(const Key('urgentSwitch')));
      await tester.pump();
      expect(
        tester.widget<Switch>(find.byKey(const Key('urgentSwitch'))).value,
        isTrue,
      );

      await tester.scrollUntilVisible(
        inEditor(find.byKey(const Key('taskDelete'))),
        200,
        scrollable: _editorScrollable(),
      );
      expect(inEditor(find.byKey(const Key('taskDelete'))), findsOneWidget);
    },
  );

  testWidgets('oldalmenü: nyitott feladatok száma jelvényben', (tester) async {
    final db = await _seed();
    await _pumpApp(tester, db);
    final badge = find.byKey(const Key('navBadge-p1'));
    expect(badge, findsOneWidget);
    expect(
      find.descendant(of: badge, matching: find.text('3')),
      findsOneWidget,
    );
  });

  testWidgets('a régi material téma is az app színeit kapja', (tester) async {
    final db = await _seed();
    await _pumpApp(tester, db);
    final ctx = tester.element(find.byType(Scaffold).first);
    expect(fm.Theme.of(ctx).colorScheme.primary, AppColors.brand);
  });

  testWidgets('nemrég lezárt: lezárás szerint csökkenő sorrend', (
    tester,
  ) async {
    final db = await _seed();
    await db.collection('tasks').doc('t6').set({
      'access': ['u1'],
      'projectId': 'p1',
      'listId': '',
      'title': 'Régi',
      'isDone': true,
      'completedAt': DateTime.now().subtract(const Duration(days: 3)),
      'createdAt': DateTime.now(),
    });
    final container = await _pumpApp(tester, db);
    container
        .read(appRouterProvider)
        .go(AppRoutes.projectSection('p1', ProjectSection.tasks));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('projectRecentlyDoneTab')));
    await tester.pumpAndSettle();
    expect(find.text('Tej'), findsNothing);
    final alma = tester.getTopLeft(find.text('Alma')).dy;
    final regi = tester.getTopLeft(find.text('Régi')).dy;
    expect(alma, lessThan(regi));
  });

  testWidgets('külön kereszt- és vezetéknév: nyelvváltáskor is keresztnév', (
    tester,
  ) async {
    final db = await _seed();
    // A régi teljes név magyar sorrendű, a profilban külön mezők vannak.
    await db.collection('users').doc('u1').set({
      'firstName': 'Elek',
      'lastName': 'Teszt',
    });
    await _pumpApp(tester, db, locale: const Locale('en'));
    expect(find.textContaining('Elek!'), findsOneWidget);
    expect(find.textContaining('Teszt!'), findsNothing);
  });

  testWidgets('telefonon a dátum és az időpont alsó panelen', (tester) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db, size: const Size(400, 800));
    container.read(appRouterProvider).go(AppRoutes.task('t1'));
    await tester.pumpAndSettle();
    final dateChip = find.byKey(const Key('dueDateChip'));
    await tester.scrollUntilVisible(
      dateChip,
      200,
      scrollable: _editorScrollable(),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dátum'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('dateSheet')), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
    await tester.tap(find.byKey(const Key('pickerConfirm')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: dateChip, matching: find.text('Ma')),
      findsOneWidget,
    );

    await tester.tap(find.text('Időpont'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('timeSheet')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('timeHour')), '14');
    await tester.enterText(find.byKey(const Key('timeMinute')), '30');
    await tester.tap(find.byKey(const Key('pickerConfirm')));
    await tester.pumpAndSettle();
    expect(find.text('14:30'), findsOneWidget);
  });

  testWidgets('bejelentkezés oldalon nyelvválasztó', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (context, ref, _) => MaterialApp(
            locale: ref.watch(localeProvider) ?? const Locale('hu'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
            ],
            home: const AuthLayout(title: 'Belépés', children: []),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('HU'), findsOneWidget);
    await tester.tap(find.byKey(const Key('authLanguage')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English').last);
    await tester.pumpAndSettle();
    expect(container.read(localeProvider), const Locale('en'));
    expect(find.text('EN'), findsOneWidget);
  });

  testWidgets('napi cél: beállításokban állítható, a részfeladat is számít', (
    tester,
  ) async {
    final db = await _seed();
    await db.collection('tasks').doc('t1').update({
      'subtasks': [
        {'id': 's1', 'title': 'Laktózmentes', 'isDone': false},
      ],
    });
    final container = await _pumpApp(tester, db);
    expect(find.text('1/5'), findsOneWidget);

    container.read(appRouterProvider).go('/settings/goals');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('goalMore')));
    await tester.pumpAndSettle();
    expect(find.text('1/6'), findsOneWidget);
    final profile = await db.collection('users').doc('u1').get();
    expect(profile.data()?['dailyGoal'], 6);

    // A listában kinyitható a feladat, a részfeladat kipipálható.
    container.read(appRouterProvider).go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();
    expect(find.text('Laktózmentes'), findsNothing);
    await tester.tap(find.byKey(const Key('expand-t1')));
    await tester.pumpAndSettle();
    final sub = find.byKey(const ValueKey('sub-s1'));
    expect(sub, findsOneWidget);
    await tester.tap(find.descendant(of: sub, matching: find.byType(Checkbox)));
    await tester.pumpAndSettle();
    expect(find.text('2/6'), findsOneWidget);
  });

  testWidgets('összesítő: legfeljebb 5 elem, további feladatok a keresésben', (
    tester,
  ) async {
    final db = await _seed();
    for (var i = 0; i < 6; i++) {
      await db.collection('tasks').doc('u$i').set({
        'access': ['u1'],
        'projectId': 'p1',
        'listId': '',
        'title': 'Sürgős $i',
        'isDone': false,
        'isUrgent': true,
        'createdAt': DateTime.now(),
      });
    }
    await _pumpApp(tester, db);
    // 7 sürgős (Kenyér + 6): 5 látszik, 2 a „további” mögött.
    final more = find.byKey(const Key('more-urgent'));
    expect(more, findsOneWidget);
    expect(find.text('További feladatok (2)'), findsOneWidget);
    // A sürgős szegmensben nincs külön sürgős jelölés a soron.
    expect(find.byIcon(Icons.flag_rounded), findsOneWidget);
    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(find.text('Feladatok (7)'), findsOneWidget);
  });

  testWidgets('címkefelhő: egységes betűméret', (tester) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();
    double size(String tag) {
      final rich = tester.widget<Text>(
        find.descendant(
          of: find.byKey(ValueKey('tag-$tag')).first,
          matching: find.byType(Text),
        ),
      );
      return rich.style!.fontSize!;
    }

    expect(size('bolt'), size('kert'));
  });

  testWidgets('adatlap: hely útvonal, sorrend, cím hiba a mezőnél', (
    tester,
  ) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tej'));
    await tester.pumpAndSettle();
    // A fejléc mutatja, hol van a feladat: Otthon / Tej.
    expect(
      find.descendant(
        of: find.byType(ProjectBreadcrumb),
        matching: find.text('Otthon'),
      ),
      findsOneWidget,
    );
    // Projekthez rendelt feladat nem helyezhető át.
    expect(find.byType(TaskLocationPicker), findsNothing);
    // Széles képernyőn a tulajdonságok oldalsávban: sürgős, majd határidő.
    final side = find.byKey(const Key('taskProperties'));
    Finder inSide(Finder f) => find.descendant(of: side, matching: f);
    double y(Finder f) => tester.getTopLeft(f).dy;
    expect(inSide(find.text('Sürgős')), findsOneWidget);
    expect(
      y(inSide(find.text('Sürgős'))),
      lessThan(y(inSide(find.text('Határidő / emlékeztető')))),
    );
    // A részfeladatok a bal oldali fő részben vannak.
    expect(inSide(find.text('Részfeladatok')), findsNothing);
    expect(find.text('Részfeladatok'), findsOneWidget);
    // Üres cím: hiba a mező alatt, nincs snackbar.
    await tester.enterText(find.byKey(const Key('taskTitleField')), '');
    await _saveTask(tester);
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    final field = tester.widget<TextField>(
      find.byKey(const Key('taskTitleField')),
    );
    expect(field.decoration?.errorText, isNotNull);
  });

  testWidgets('beállítások almenü betűmérete egyezik a főmenüével', (
    tester,
  ) async {
    final db = await _seed();
    await _pumpApp(tester, db);
    await tester.tap(find.byKey(const Key('navUser')));
    await tester.pumpAndSettle();
    double fontSize(Finder f) =>
        tester.renderObject<RenderParagraph>(f).text.style?.fontSize ??
        DefaultTextStyle.of(tester.element(f)).style.fontSize!;
    expect(fontSize(find.text('Megjelenés')), fontSize(find.text('Keresés')));
  });

  testWidgets('emlékeztető: határidő nélkül tiltott, mentéskor remindAt', (
    tester,
  ) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go(AppRoutes.task('t1'));
    await tester.pumpAndSettle();
    final picker = find.byKey(const Key('reminderPicker'));
    await tester.scrollUntilVisible(
      picker,
      200,
      scrollable: _editorScrollable(),
    );
    expect(tester.widget<PopupMenuButton<int>>(picker).enabled, isFalse);
    await tester.tap(find.text('Holnap'));
    await tester.pumpAndSettle();
    expect(tester.widget<PopupMenuButton<int>>(picker).enabled, isTrue);
    await tester.tap(picker);
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 nappal előtte').last);
    await tester.pumpAndSettle();
    expect(find.text('1 nappal előtte'), findsOneWidget);
    await _saveTask(tester);
    await tester.pumpAndSettle();

    final saved = (await db.doc('tasks/t1').get()).data()!;
    expect(saved['reminder'], {'minutesBefore': 24 * 60});
    final now = DateTime.now();
    final remindAt = DateTime(now.year, now.month, now.day, 9);
    expect(FirestoreConverters.toDateTime(saved['remindAt']), remindAt);
    // Csak jövőbeli emlékeztető élesedik (a múltbeli nem megy ki).
    expect(saved['reminderSent'], !remindAt.isAfter(now));
  });

  testWidgets('értesítések listája, olvasatlan jelvény, olvasottnak jelölés', (
    tester,
  ) async {
    final db = await _seed();
    await db.collection('users/u1/notifications').doc('n1').set({
      'title': 'Emlékeztető',
      'body': 'Tej',
      'taskId': 't1',
      'createdAt': DateTime.now(),
      'read': false,
    });
    await _pumpApp(tester, db);
    final badge = find.byKey(const Key('navBadge-notifications'));
    expect(
      find.descendant(of: badge, matching: find.text('1')),
      findsOneWidget,
    );
    await tester.tap(find.text('Értesítések'));
    await tester.pumpAndSettle();
    expect(find.text('Emlékeztető'), findsOneWidget);
    await tester.tap(find.text('Emlékeztető'));
    await tester.pumpAndSettle();
    // Megnyílik a feladat, és olvasott lesz.
    expect(find.byType(TaskEditorSheet), findsOneWidget);
    final n = await db.collection('users/u1/notifications').doc('n1').get();
    expect(n.data()?['read'], isTrue);
    expect(badge, findsNothing);
  });

  testWidgets('az olvasatlan értesítés a főképernyőn marad', (tester) async {
    final db = await _seed();
    final col = db.collection('users/u1/notifications');
    await col.doc('n1').set({
      'title': 'Tej emlékeztető',
      'body': '',
      'taskId': 't1',
      'kind': 'scheduled',
      'createdAt': DateTime.now(),
      'read': false,
    });
    await col.doc('n2').set({
      'title': 'Rendszerüzenet',
      'body': '',
      'kind': 'system',
      'createdAt': DateTime.now(),
      'read': false,
    });
    await _pumpApp(tester, db);
    await tester.pumpAndSettle();
    expect(find.text('Új értesítések'), findsOneWidget);
    expect(find.byKey(const ValueKey('homeNotification-n1')), findsOneWidget);
    expect(find.byKey(const ValueKey('homeNotification-n2')), findsOneWidget);

    // A feladat elkészült: eltűnik.
    await db.doc('tasks/t1').update({'isDone': true});
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('homeNotification-n1')), findsNothing);

    // Olvasottnak jelölve: eltűnik.
    await tester.tap(find.byKey(const Key('notificationMenu-n2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('toggleRead-n2')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('homeNotification-n2')), findsNothing);
    expect(find.text('Új értesítések'), findsNothing);

    // Az értesítések oldalán az olvasott más ikont kap.
    await tester.tap(find.text('Értesítések'));
    await tester.pumpAndSettle();
    final icon = tester.widget<Icon>(
      find.byKey(const Key('notificationKind-n2-system')),
    );
    expect(icon.icon, Icons.mark_chat_read_outlined);
    final unread = tester.widget<Icon>(
      find.byKey(const Key('notificationKind-n1-scheduled')),
    );
    expect(unread.icon, Icons.alarm_rounded);
  });

  testWidgets('a törölt feladat értesítése üzenetet mutat', (tester) async {
    final db = await _seed();
    await db.collection('users/u1/notifications').doc('n2').set({
      'title': 'Régi emlékeztető',
      'body': '',
      'taskId': 'nincs-ilyen',
      'createdAt': DateTime.now(),
      'read': false,
    });
    await _pumpApp(tester, db);
    await tester.tap(find.text('Értesítések'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Régi emlékeztető'));
    await tester.pumpAndSettle();
    expect(find.byType(TaskEditorSheet), findsNothing);
    expect(find.text('Ez a feladat már nem létezik.'), findsOneWidget);
  });

  testWidgets('lezárt feladat is megnyílik az értesítésből', (tester) async {
    final db = await _seed();
    await db.doc('tasks/t1').update({
      'isDone': true,
      'completedAt': DateTime.now(),
      'remindAt': null,
      'reminderSent': false,
    });
    await db.collection('users/u1/notifications').doc('n3').set({
      'title': 'Lezárt emlékeztető',
      'body': 'Tej',
      'taskId': 't1',
      'createdAt': DateTime.now(),
      'read': false,
    });
    await _pumpApp(tester, db);
    await tester.tap(find.text('Értesítések'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lezárt emlékeztető'));
    await tester.pumpAndSettle();
    expect(find.text('Ez a feladat már nem létezik.'), findsNothing);
    expect(find.byType(TaskEditorSheet), findsOneWidget);
  });

  testWidgets('kiküldött emlékeztető szerkesztéskor nem élesedik újra', (
    tester,
  ) async {
    final db = await _seed();
    final past = DateTime.now().subtract(const Duration(minutes: 2));
    await db.doc('tasks/t1').update({
      'dueDate': past.add(const Duration(minutes: 1)),
      'hasDueTime': true,
      'reminder': {'minutesBefore': 1},
      'remindAt': past,
      'reminderSent': true,
    });
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tej'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('taskTitleField')), 'Tej 2');
    await _saveTask(tester);
    await tester.pumpAndSettle();
    final saved = (await db.doc('tasks/t1').get()).data()!;
    expect(saved['title'], 'Tej 2');
    expect(saved['reminderSent'], isTrue);
  });

  testWidgets('részfeladat címe szerkeszthető', (tester) async {
    final db = await _seed();
    await db.doc('tasks/t1').update({
      'subtasks': [
        {'id': 's1', 'title': 'Laktózmentes', 'isDone': false},
      ],
    });
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tej'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('subtaskTitle-s1')),
      'Zsírszegény',
    );
    await _saveTask(tester);
    await tester.pumpAndSettle();
    final saved = (await db.doc('tasks/t1').get()).data()!;
    expect((saved['subtasks'] as List).single['title'], 'Zsírszegény');
  });

  testWidgets('lezárt feladatoknál látszik a lezárás ideje', (tester) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go('/recently-done');
    await tester.pumpAndSettle();
    expect(find.textContaining('Lezárva: '), findsOneWidget);
  });

  testWidgets('értesítés visszaállítható olvasatlanra', (tester) async {
    final db = await _seed();
    await db.collection('users/u1/notifications').doc('n4').set({
      'title': 'Emlékeztető',
      'body': 'Tej',
      'taskId': 't1',
      'createdAt': DateTime.now(),
      'read': true,
    });
    await _pumpApp(tester, db);
    await tester.tap(find.text('Értesítések'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('notificationMenu-n4')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('toggleRead-n4')));
    await tester.pumpAndSettle();
    final n = await db.doc('users/u1/notifications/n4').get();
    expect(n.data()?['read'], isFalse);
    await tester.tap(find.byKey(const Key('notificationMenu-n4')));
    await tester.pumpAndSettle();
    expect(find.text('Olvasottnak jelölés'), findsOneWidget);
  });

  testWidgets('push értesítés kikapcsolható a beállításokban', (tester) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go('/settings/notifications');
    await tester.pumpAndSettle();
    expect(container.read(pushOnDeviceProvider), isTrue);
    await tester.tap(find.byKey(const Key('pushToggle')));
    await tester.pumpAndSettle();
    expect(container.read(pushOnDeviceProvider), isFalse);
    final prefs = container.read(sharedPreferencesProvider);
    expect(prefs.getBool('pushOnDevice'), isFalse);
  });

  testWidgets('értesítések törlése egyenként és mind', (tester) async {
    final db = await _seed();
    for (final id in ['n1', 'n2', 'n3']) {
      await db.collection('users/u1/notifications').doc(id).set({
        'title': 'Emlékeztető $id',
        'body': '',
        'taskId': 't1',
        'createdAt': DateTime.now(),
        'read': true,
      });
    }
    await _pumpApp(tester, db);
    await tester.tap(find.text('Értesítések'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('notificationMenu-n1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('deleteNotification-n1')));
    await tester.pumpAndSettle();
    expect(find.text('Emlékeztető n1'), findsNothing);
    expect(
      (await db.collection('users/u1/notifications').get()).docs,
      hasLength(2),
    );
    await tester.tap(find.byKey(const Key('deleteAllNotifications')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Összes törlése').last);
    await tester.pumpAndSettle();
    expect((await db.collection('users/u1/notifications').get()).docs, isEmpty);
    expect(find.text('Még nincs értesítés.'), findsOneWidget);
  });

  testWidgets('telefonon balra húzva törölhető a feladat, visszavonható', (
    tester,
  ) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db, size: const Size(390, 844));
    container.read(appRouterProvider).go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();
    await tester.drag(find.text('Tej'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect((await db.doc('tasks/t1').get()).exists, isFalse);
    expect(find.text('Feladat törölve'), findsOneWidget);
    await tester.tap(find.text('Visszavonás'));
    await tester.pumpAndSettle();
    final restored = await db.doc('tasks/t1').get();
    expect(restored.data()?['title'], 'Tej');
  });

  testWidgets('az alsó értesítősáv 10 mp után magától eltűnik', (tester) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db, size: const Size(390, 844));
    container.read(appRouterProvider).go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();
    await tester.drag(find.text('Tej'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('Feladat törölve'), findsOneWidget);
    await tester.pump(const Duration(seconds: 9));
    expect(find.text('Feladat törölve'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Feladat törölve'), findsNothing);
  });

  testWidgets('telefonon félig húzva archiválható a feladat', (tester) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db, size: const Size(390, 844));
    container.read(appRouterProvider).go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();
    await tester.drag(find.text('Tej'), const Offset(-120, 0));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('swipeArchive-t1')), findsOneWidget);
    expect(find.byKey(const Key('swipeDelete-t1')), findsOneWidget);
    expect((await db.doc('tasks/t1').get()).exists, isTrue);
    await tester.tap(find.byKey(const Key('swipeArchive-t1')));
    await tester.pumpAndSettle();
    final saved = (await db.doc('tasks/t1').get()).data()!;
    expect(saved['isDone'], isTrue);
  });

  testWidgets('telefonon az értesítés menüje alulról nyílik', (tester) async {
    final db = await _seed();
    await db.collection('users/u1/notifications').doc('n1').set({
      'title': 'Emlékeztető',
      'body': 'Tej',
      'taskId': 't1',
      'createdAt': DateTime.now(),
      'read': false,
    });
    final container = await _pumpApp(tester, db, size: const Size(390, 844));
    container.read(appRouterProvider).go('/notifications');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('notificationMenu-n1')));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    await tester.tap(find.byKey(const Key('deleteNotification-n1')));
    await tester.pumpAndSettle();
    expect((await db.collection('users/u1/notifications').get()).docs, isEmpty);
  });

  testWidgets('feladat szerkesztésekor nem ugrik vissza a fókusz a címre', (
    tester,
  ) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db, size: const Size(390, 844));
    container.read(appRouterProvider).go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tej'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('taskTitleField')));
    await tester.pumpAndSettle();
    bool editing() => tester
        .widgetList<EditableText>(find.byType(EditableText))
        .any((e) => e.focusNode.hasFocus);
    expect(editing(), isTrue);
    await tester.tap(find.byKey(const Key('urgentSwitch')));
    await tester.pumpAndSettle();
    expect(editing(), isFalse);
    await tester.tap(find.byKey(const Key('dueDateChip')));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(editing(), isFalse);
  });

  testWidgets('telefonon egyszerre csak egy elem csúszik ki', (tester) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db, size: const Size(390, 844));
    container.read(appRouterProvider).go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();
    await tester.drag(find.text('Tej'), const Offset(-120, 0));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('swipeDelete-t1')), findsOneWidget);
    await tester.drag(find.text('Kenyér'), const Offset(-120, 0));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('swipeDelete-t2')), findsOneWidget);
    expect(find.byKey(const Key('swipeDelete-t1')), findsNothing);
  });

  testWidgets('asztalin a címke helyben adható hozzá, szűkülő listával', (
    tester,
  ) async {
    final db = await _seed();
    for (final t in ['bolt', 'reggeli', 'kert']) {
      await db.doc('users/u1/tags/$t').set({'name': t});
    }
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tej'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('tagAddChip')),
      200,
      scrollable: _editorScrollable(),
    );
    await tester.ensureVisible(find.byKey(const Key('tagAddChip')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tagAddChip')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('tagSuggestion-kert')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('tagField')), 'zz');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('tagSuggestion-kert')), findsNothing);
    await tester.enterText(find.byKey(const Key('tagField')), 'ke');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('tagSuggestion-kert')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('selectedTag-kert')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('tagField')), 'piac');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('selectedTag-piac')), findsOneWidget);
    expect(find.byKey(const Key('tagField')), findsOneWidget);
    await _saveTask(tester);
    await tester.pumpAndSettle();
    final saved = (await db.doc('tasks/t1').get()).data()!;
    expect(saved['tags'], ['bolt', 'reggeli', 'kert', 'piac']);
  });

  testWidgets('telefonon a címke alulról felúszó lapon adható hozzá', (
    tester,
  ) async {
    final db = await _seed();
    for (final t in ['bolt', 'reggeli', 'kert']) {
      await db.doc('users/u1/tags/$t').set({'name': t});
    }
    final container = await _pumpApp(tester, db, size: const Size(390, 844));
    container.read(appRouterProvider).go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tej'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('tagAddChip')),
      200,
      scrollable: _editorScrollable(),
    );
    await tester.ensureVisible(find.byKey(const Key('tagAddChip')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tagAddChip')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tagSheetField')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('tagSuggestion-kert')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('tagSheetField')), 'piac');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tagSheetDone')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('selectedTag-piac')), findsOneWidget);
    await _saveTask(tester);
    await tester.pumpAndSettle();
    final saved = (await db.doc('tasks/t1').get()).data()!;
    expect(saved['tags'], ['bolt', 'reggeli', 'kert', 'piac']);
  });

  testWidgets('telefonon az ismétlés alulról felúszó lapon választható', (
    tester,
  ) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db, size: const Size(390, 844));
    container.read(appRouterProvider).go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tej'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('recurrenceUnit')),
      200,
      scrollable: _editorScrollable(),
    );
    await tester.ensureVisible(find.byKey(const Key('recurrenceUnit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('recurrenceUnit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sheetOption-1')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sheetOption-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sheetOption-1')), findsNothing);
    await _saveTask(tester);
    await tester.pumpAndSettle();
    final saved = (await db.doc('tasks/t1').get()).data()!;
    expect((saved['recurrence'] as Map)['unit'], 'day');
  });

  testWidgets('értesítések típus szerint megkülönböztetve és szűrhetők', (
    tester,
  ) async {
    final db = await _seed();
    final col = db.collection('users/u1/notifications');
    final at = DateTime.now();
    await col.doc('n1').set({
      'title': 'Emlékeztető A',
      'body': 'Tej',
      'taskId': 't1',
      'kind': 'scheduled',
      'createdAt': at,
      'read': false,
    });
    await col.doc('n2').set({
      'title': 'Emlékeztető B',
      'body': 'Kenyér',
      'taskId': 't2',
      'kind': 'recurring',
      'createdAt': at,
      'read': false,
    });
    // Régi, típus nélküli bejegyzés feladat nélkül: rendszerüzenet.
    await col.doc('n3').set({
      'title': 'Karbantartás',
      'body': 'Ma este',
      'taskId': null,
      'createdAt': at,
      'read': false,
    });
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go('/notifications');
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('notificationKind-n1-scheduled')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('notificationKind-n2-recurring')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('notificationKind-n3-system')), findsOneWidget);
    expect(find.textContaining('Rendszerüzenet'), findsOneWidget);
    await tester.tap(find.byKey(const Key('notifFilter-system')));
    await tester.pumpAndSettle();
    expect(find.text('Karbantartás'), findsOneWidget);
    expect(find.text('Emlékeztető A'), findsNothing);
    expect(find.text('Emlékeztető B'), findsNothing);
    // Rendszerüzenetre koppintva nincs „nem létező feladat” hiba.
    await tester.tap(find.text('Karbantartás'));
    await tester.pumpAndSettle();
    expect(find.text('Ez a feladat már nem létezik.'), findsNothing);
    await tester.tap(find.byKey(const Key('notifFilter-all')));
    await tester.pumpAndSettle();
    expect(find.text('Emlékeztető A'), findsOneWidget);
  });

  testWidgets('kritikus frissítésnél a frissítés panel zárja el az appot', (
    tester,
  ) async {
    final db = await _seed();
    await _pumpApp(
      tester,
      db,
      overrides: [
        appConfigProvider.overrideWith(
          (ref) => Stream.value({
            'minVersion': {'android': '1.1.0', 'ios': '1.1.0'},
          }),
        ),
      ],
    );
    expect(find.byKey(const Key('requiredUpdate')), findsOneWidget);
    expect(find.text('Frissítés szükséges'), findsOneWidget);
    expect(find.text('Összesítő'), findsNothing);
  });

  testWidgets('sima frissítésnél (régebbi minimum) nincs panel', (
    tester,
  ) async {
    final db = await _seed();
    await _pumpApp(
      tester,
      db,
      overrides: [
        appConfigProvider.overrideWith(
          (ref) => Stream.value({
            'minVersion': {'android': '1.0.0', 'ios': '0.9'},
          }),
        ),
      ],
    );
    expect(find.byKey(const Key('requiredUpdate')), findsNothing);
    expect(find.text('Keresés'), findsOneWidget);
  });

  testWidgets('telefonon rövid köszönés, egy sorban a menüvel', (tester) async {
    final db = await _seed();
    await _pumpApp(tester, db, size: const Size(390, 844));
    final title = find.descendant(
      of: find.byType(AppBar),
      matching: find.textContaining('Szia'),
    );
    expect(title, findsOneWidget);
    final menu = tester.getCenter(find.byTooltip('Menü').first);
    expect((tester.getCenter(title).dy - menu.dy).abs(), lessThan(2));
  });

  testWidgets('hosszú húzásnál a Törlés animálva tölti ki a sávot', (
    tester,
  ) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db, size: const Size(390, 844));
    container.read(appRouterProvider).go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();
    final g = await tester.startGesture(tester.getCenter(find.text('Tej')));
    await g.moveBy(const Offset(-20, 0));
    await g.moveBy(const Offset(-120, 0));
    await tester.pump();
    final archive = find.byKey(const Key('swipeArchive-t1'));
    final start = tester.getSize(archive).width;
    await g.moveBy(const Offset(-200, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    // Félúton: a többi gomb még látszik, de már keskenyebb.
    final mid = tester.getSize(archive).width;
    expect(mid, greaterThan(0));
    await tester.pump(const Duration(milliseconds: 300));
    expect(archive, findsNothing);
    expect(find.byKey(const Key('swipeDelete-t1')), findsOneWidget);
    expect(start, greaterThan(0));
    await g.up();
    await tester.pumpAndSettle();
    expect((await db.doc('tasks/t1').get()).exists, isFalse);
  });

  testWidgets('asztalin az értesítés szűrők a lista szélétől kezdődnek', (
    tester,
  ) async {
    final db = await _seed();
    await db.collection('users/u1/notifications').doc('n1').set({
      'title': 'Emlékeztető',
      'body': 'Tej',
      'taskId': 't1',
      'createdAt': DateTime.now(),
      'read': false,
    });
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go('/notifications');
    await tester.pumpAndSettle();
    // A szűrők a lista (tartalom) bal szélétől kezdődnek.
    final chip = tester.getTopLeft(find.byKey(const Key('notifFilter-all')));
    final card = tester.getTopLeft(find.byType(Card).first);
    expect((chip.dx - card.dx).abs(), lessThan(2));
    expect(chip.dx, greaterThan(100));
    // Csak négy szűrő: a visszatérő az ütemezettbe tartozik.
    expect(find.byKey(const Key('notifFilter-recurring')), findsNothing);
    expect(find.byKey(const Key('notifFilter-mention')), findsNothing);
    expect(find.byKey(const Key('notifFilter-invite')), findsOneWidget);
  });

  testWidgets('jegyzet jelszóval zárolható és titkosítva tárolódik', (
    tester,
  ) async {
    final db = await _seed();
    // A kulcsletét (elfelejtett jelszóhoz) fizetős csomagban van.
    await db.doc('subscriptions/u1').set({'tier': 'pro'});
    final store = _FakeKeyStore();
    final resets = _FakeResetService();
    final container = await _pumpApp(
      tester,
      db,
      keyStore: store,
      resetService: resets,
    );
    container
        .read(appRouterProvider)
        .go(AppRoutes.projectSection('p1', ProjectSection.notes));
    await tester.pumpAndSettle();

    // Jelszó beállítása a jegyzet menüjéből.
    await tester.tap(find.byKey(const Key('noteMenu-n1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('noteChangePassword')), findsNothing);
    await tester.tap(find.byKey(const Key('noteSetPassword')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('noteNewPassword')), 'titok');
    await tester.enterText(
      find.byKey(const Key('noteConfirmPassword')),
      'titok',
    );
    await tester.tap(find.byKey(const Key('notePasswordSave')));
    await tester.pumpAndSettle();
    final saved = (await db.doc('notes/n1').get()).data()!;
    final lock = NoteLock.fromMap(saved['lock'])!;
    final key = await lock.unwrap('titok');
    expect(key, hasLength(32));
    expect(await lock.unwrap('rossz'), isNull);
    // A jegyzetkulcs letétbe került.
    expect(resets.escrowed['n1'], key);
    // A szerveren a tartalom titkosítva van.
    expect(saved['content'], isNull);
    expect(saved['enc'], isA<Map>());
    expect(saved.toString().contains('kenyér'), isFalse);
    expect(find.byKey(const Key('noteLockIcon-n1')), findsOneWidget);

    // Zárolás, majd megnyitva a feloldó képernyő jelenik meg.
    await tester.tap(find.byKey(const Key('noteMenu-n1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('noteLockNow')));
    await tester.pumpAndSettle();
    // Zárolva nem módosítható a jelszó, és nem törölhető a jegyzet.
    await tester.tap(find.byKey(const Key('noteMenu-n1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('noteChangePassword')), findsNothing);
    expect(find.byKey(const Key('noteRemovePassword')), findsNothing);
    expect(find.byKey(const Key('noteDelete')), findsNothing);
    await tester.tap(find.byKey(const Key('noteOpen')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lockedNote')), findsOneWidget);
    expect(find.byKey(const Key('noteEditor')), findsNothing);

    // Hibás, majd helyes jelszó, Face ID / Touch ID engedélyezéssel.
    await tester.enterText(find.byKey(const Key('notePassword')), 'rossz');
    await tester.tap(find.byKey(const Key('noteUnlock')));
    await tester.pumpAndSettle();
    expect(find.text('Hibás jelszó.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('notePassword')), 'titok');
    expect(find.byKey(const Key('noteSync')), findsNothing);
    await tester.tap(find.byKey(const Key('noteRemember')));
    await tester.pump();
    // iCloud-kulcskarikás szinkronizálás csak a biometriával együtt.
    await tester.tap(find.byKey(const Key('noteSync')));
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(
      tester.element(find.byKey(const Key('noteUnlock'))),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('noteUnlock')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('noteEditor')), findsOneWidget);
    expect(_noteText(tester), contains('kenyér'));
    expect(store.values['n1'], key);
    expect(store.synced, contains('n1'));

    // Újra zárolva: biometriával nyitható, jelszó nélkül.
    container.read(noteKeysProvider.notifier).lock('n1');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('noteUnlockBiometric')), findsOneWidget);
    await tester.tap(find.byKey(const Key('noteUnlockBiometric')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('noteEditor')), findsOneWidget);

    // Feloldva a jelszó módosítható; a zár kikapcsolása visszafejti.
    await tester.tap(find.byKey(const Key('noteScreenMenu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('noteChangePassword')));
    await tester.pumpAndSettle();
    final sync = tester.widget<CheckboxListTile>(
      find.descendant(
        of: find.byKey(const Key('noteNewSync')),
        matching: find.byType(CheckboxListTile),
      ),
    );
    expect(sync.value, isTrue);
    await tester.tap(find.text('Mégse'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('noteScreenMenu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('noteRemovePassword')));
    await tester.pumpAndSettle();
    final plain = (await db.doc('notes/n1').get()).data()!;
    expect(plain['lock'], isNull);
    expect(plain['enc'], isNull);
    expect(plain['content'], contains('kenyér'));
    expect(store.values.containsKey('n1'), isFalse);
  });

  testWidgets('elfelejtett jegyzet jelszó: kód e-mailben, kulcs a letétből', (
    tester,
  ) async {
    final db = await _seed();
    final key = NoteCrypto.newKey();
    await _lockNote(db, 'n1', 'regi', key);
    final resets = _FakeResetService()..escrowed['n1'] = key;
    final container = await _pumpApp(tester, db, resetService: resets);
    container.read(appRouterProvider).go(AppRoutes.note('p1', 'n1'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lockedNote')), findsOneWidget);
    await tester.tap(find.byKey(const Key('noteForgot')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kód küldése'));
    await tester.pumpAndSettle();
    expect(find.textContaining('go**@example.com'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('noteResetCode')), '123456');
    await tester.enterText(find.byKey(const Key('noteNewPassword')), 'uj12');
    await tester.enterText(
      find.byKey(const Key('noteConfirmPassword')),
      'uj12',
    );
    await tester.tap(find.byKey(const Key('notePasswordSave')));
    await tester.pumpAndSettle();
    expect(resets.confirmedCode, '123456');
    final lock = NoteLock.fromMap(
      (await db.doc('notes/n1').get()).data()!['lock'],
    )!;
    // Ugyanaz a jegyzetkulcs, új jelszóval.
    expect(await lock.unwrap('uj12'), key);
    expect(find.byKey(const Key('noteEditor')), findsOneWidget);
    expect(_noteText(tester), contains('kenyér'));
  });

  testWidgets('telefonon a jegyzet hozzáadása alulról felúszó lapon', (
    tester,
  ) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db, size: const Size(390, 844));
    final router = container.read(appRouterProvider);
    router.go(AppRoutes.projectSection('p1', ProjectSection.notes));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Új jegyzet'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(BottomSheet), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Ötletek');
    await tester.tap(find.text('Létrehozás'));
    await tester.pumpAndSettle();
    // Létrehozás után megnyílik.
    expect(find.byKey(const Key('noteEditor')), findsOneWidget);
    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      startsWith('/project/p1/note/'),
    );
  });

  testWidgets('projekt állapotai: szerkesztés, board nézet, áthúzás', (
    tester,
  ) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db, size: const Size(1400, 900));
    container.read(appRouterProvider).go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();

    // Új állapot a kettő közé (a projekt beállításaiban).
    await tester.tap(find.byKey(const Key('projectSettings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('projectStates')));
    await tester.pumpAndSettle();
    expect(find.text('Backlog'), findsWidgets);
    await tester.tap(find.byKey(const Key('stateAdd')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('stateName-1')), 'Folyamatban');
    await tester.tap(find.byKey(const Key('statesSave')));
    await tester.pumpAndSettle();
    final states =
        (await db.doc('projects/p1').get()).data()!['states'] as List;
    expect(
      [for (final s in states) s['name']],
      ['Backlog', 'Folyamatban', 'Kész'],
    );
    final doing = states[1]['id'] as String;
    container.read(appRouterProvider).go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();

    // Board (a projekt menüjéből): oszlopok az állapotok szerint.
    await tester.tap(find.byKey(const Key('navSection-board')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('taskBoard')), findsOneWidget);
    // A vízszintes görgetés a teljes tartalomterületen működik, az üres
    // rész fölött is (kevés feladatnál is az ablak aljáig ér).
    expect(
      tester.getSize(find.byKey(const Key('taskBoard'))).height,
      greaterThan(600),
    );
    expect(find.byKey(const Key('boardColumn-todo')), findsOneWidget);
    expect(find.byKey(Key('boardColumn-$doing')), findsOneWidget);
    expect(find.byKey(const Key('boardColumn-done')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('boardColumn-done')),
        matching: find.text('Alma'),
      ),
      findsOneWidget,
    );

    // Áthúzás a „Folyamatban” oszlopba, majd a „Kész”-be.
    Future<void> drag(String title, Key column) async {
      final from = tester.getCenter(find.text(title));
      final to = tester.getCenter(find.byKey(column));
      final g = await tester.startGesture(from);
      await tester.pump(const Duration(milliseconds: 50));
      await g.moveBy(const Offset(20, 0));
      await tester.pump();
      await g.moveTo(to);
      await tester.pump();
      await g.up();
      await tester.pumpAndSettle();
    }

    await drag('Tej', Key('boardColumn-$doing'));
    var t1 = (await db.doc('tasks/t1').get()).data()!;
    expect(t1['stateId'], doing);
    expect(t1['isDone'], isFalse);
    expect(
      find.descendant(
        of: find.byKey(Key('boardColumn-$doing')),
        matching: find.text('Tej'),
      ),
      findsOneWidget,
    );
    await drag('Tej', const Key('boardColumn-done'));
    t1 = (await db.doc('tasks/t1').get()).data()!;
    expect(t1['isDone'], isTrue);
  });

  testWidgets('telefonon nincs board nézet, a lista mutatja az állapotot', (
    tester,
  ) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db, size: const Size(390, 844));
    // Még ha a board címét nyitják is meg, telefonon lista.
    container
        .read(appRouterProvider)
        .go(AppRoutes.projectSection('p1', ProjectSection.board));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('taskBoard')), findsNothing);
    expect(find.text('Tej'), findsOneWidget);
    // A fiók projekt menüjében telefonon nincs board.
    await tester.tap(find.byTooltip('Menü'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('navSection-tasks')), findsOneWidget);
    expect(find.byKey(const Key('navSection-board')), findsNothing);
    expect(find.byType(QuickAddField), findsNothing);
  });

  testWidgets('feladat típusa és állapota az adatlapon', (tester) async {
    final db = await _seed();
    await db.doc('projects/p1').update({
      'states': [
        {'id': 'todo', 'name': 'Teendő'},
        {'id': 'doing', 'name': 'Folyamatban'},
        {'id': 'done', 'name': 'Kész'},
      ],
    });
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tej'));
    await tester.pumpAndSettle();
    // Állapot a fejléc alatti legördülőből (azonnal mentődik).
    await tester.tap(find.byKey(const Key('taskState')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Folyamatban').last);
    await tester.pumpAndSettle();
    final bug = find.byKey(const Key('taskType-bug'));
    await tester.scrollUntilVisible(bug, 200, scrollable: _editorScrollable());
    await tester.tap(bug);
    await _saveTask(tester);
    await tester.pumpAndSettle();
    final t1 = (await db.doc('tasks/t1').get()).data()!;
    expect(t1['type'], 'bug');
    expect(t1['stateId'], 'doing');
    // Vissza a projektre: a soron a típus és a köztes állapot is látszik.
    await tester.tap(find.byKey(const Key('breadcrumbBack')));
    await tester.pumpAndSettle();
    expect(find.text('HIBA'), findsOneWidget);
    expect(find.text('Folyamatban'), findsOneWidget);
  });

  testWidgets('telefonon a jegyzet „…” menüje alulról felúszó lapon', (
    tester,
  ) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db, size: const Size(390, 844));
    container
        .read(appRouterProvider)
        .go(AppRoutes.projectSection('p1', ProjectSection.notes));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('noteMenu-n1')));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byKey(const Key('noteSetPassword')),
      ),
      findsOneWidget,
    );
    // Törlés helyett archiválás (megerősítés nélkül, visszavonható).
    expect(find.byKey(const Key('noteDelete')), findsNothing);
    await tester.tap(find.byKey(const Key('noteArchive')));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byKey(const Key('noteRow-n1')), findsNothing);

    // Az archívumban a végleges törlés megerősítése is alsó lapon jelenik
    // meg.
    await tester.tap(find.byKey(const Key('archivedNotesLink')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('archivedNoteMenu-n1')));
    await tester.pumpAndSettle();
    // Az alsó lap aljánál még ott lehet az archiválás értesítője.
    tester
        .widget<ListTile>(find.byKey(const Key('noteDeleteForever-n1')))
        .onTap!();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('Mégse'), findsOneWidget);
  });

  for (final size in [const Size(1280, 800), const Size(390, 844)]) {
    testWidgets('jegyzetlista: a cím egy soros (${size.width.toInt()} px)', (
      tester,
    ) async {
      final db = await _seed();
      await db.collection('notes').doc('n1').update({
        'title':
            'Nagyon hosszú jegyzetcím, ami biztosan nem fér el egy '
            'sorban, sőt kettőben sem, mert tényleg nagyon hosszú, '
            'még egy széles képernyőn is',
      });
      final container = await _pumpApp(tester, db, size: size);
      container
          .read(appRouterProvider)
          .go(AppRoutes.projectSection('p1', ProjectSection.notes));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final title = find.byKey(const Key('noteTitle-n1'));
      expect(tester.widget<Text>(title).maxLines, 1);
      final para = tester.renderObject<RenderParagraph>(title);
      expect(para.didExceedMaxLines, isTrue);
      final row = tester.getRect(find.byKey(const Key('noteRow-n1')));
      expect(row.contains(tester.getRect(title).center), isTrue);
    });
  }

  testWidgets('jegyzet archiválása, visszaállítása és végleges törlése', (
    tester,
  ) async {
    final db = await _seed();
    // Egy másik projekt archivált jegyzete nem jelenik meg ebben a
    // projektben.
    await db.collection('notes').doc('n9').set({
      'projectId': 'p2',
      'access': ['u1'],
      'title': 'Másik projekté',
      'archived': true,
      'createdAt': DateTime.now(),
    });
    final container = await _pumpApp(tester, db);
    final router = container.read(appRouterProvider);
    router.go(AppRoutes.projectSection('p1', ProjectSection.notes));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('archivedNotesLink')), findsNothing);

    await tester.tap(find.byKey(const Key('noteMenu-n1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('noteArchive')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('noteRow-n1')), findsNothing);
    expect(find.text('Jegyzet archiválva'), findsOneWidget);
    expect((await db.collection('notes').doc('n1').get())['archived'], true);
    expect(find.text('Archivált jegyzetek (1)'), findsOneWidget);

    // Az archívum projektenként: csak ennek a projektnek a jegyzete.
    await tester.tap(find.byKey(const Key('archivedNotesLink')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('archivedNote-n1')), findsOneWidget);
    expect(find.text('Másik projekté'), findsNothing);

    // Megnyitva sáv jelzi, hogy archivált; onnan is visszaállítható.
    await tester.tap(find.text('Bevásárlás'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('noteArchivedBanner')), findsOneWidget);
    await tester.tap(find.byKey(const Key('noteBannerRestore')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('noteArchivedBanner')), findsNothing);
    expect((await db.collection('notes').doc('n1').get())['archived'], false);

    router.go(AppRoutes.projectSection('p1', ProjectSection.notes));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('noteRow-n1')), findsOneWidget);
    expect(find.byKey(const Key('archivedNotesLink')), findsNothing);

    // Újra archiválva az archívumból visszaállítható…
    await tester.tap(find.byKey(const Key('noteMenu-n1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('noteArchive')));
    await tester.pumpAndSettle();
    router.go(AppRoutes.archivedNotes('p1'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('archivedNoteMenu-n1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('noteRestore-n1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('archivedNote-n1')), findsNothing);
    expect(
      find.text('Ebben a projektben nincs archivált jegyzet'),
      findsOneWidget,
    );

    // …vagy véglegesen törölhető.
    router.go(AppRoutes.projectSection('p1', ProjectSection.notes));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('noteMenu-n1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('noteArchive')));
    await tester.pumpAndSettle();
    router.go(AppRoutes.archivedNotes('p1'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('archivedNoteMenu-n1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('noteDeleteForever-n1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Törlés').last);
    await tester.pumpAndSettle();
    expect((await db.collection('notes').doc('n1').get()).exists, false);
    expect(find.byKey(const Key('archivedNote-n1')), findsNothing);
  });

  testWidgets('a feloldott jegyzet visszazár: elnavigáláskor és 5 perc után', (
    tester,
  ) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db);
    final keys = container.read(noteKeysProvider.notifier);
    final router = container.read(appRouterProvider);
    router.go(AppRoutes.note('p1', 'n1'));
    await tester.pumpAndSettle();

    // Másik oldalra lépve zárol.
    keys.unlock('n1', NoteCrypto.newKey());
    router.go(AppRoutes.home);
    await tester.pumpAndSettle();
    expect(container.read(noteKeysProvider), isEmpty);

    // A jegyzeten maradva aktivitás nélkül 5 perc után zárol; az aktivitás
    // újraindítja az időt.
    router.go(AppRoutes.note('p1', 'n1'));
    await tester.pumpAndSettle();
    keys.unlock('n1', NoteCrypto.newKey());
    await tester.pump(const Duration(minutes: 4));
    await tester.tapAt(const Offset(640, 400));
    await tester.pump(const Duration(minutes: 4));
    expect(container.read(noteKeysProvider), contains('n1'));
    await tester.pump(const Duration(minutes: 1, seconds: 1));
    expect(container.read(noteKeysProvider), isEmpty);
    await tester.pumpAndSettle();
  });

  testWidgets('projektlista: mappák, feladatok, utolsó frissítés', (
    tester,
  ) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go(AppRoutes.projects);
    await tester.pumpAndSettle();
    final row = find.byKey(const Key('projectRow-p1'));
    expect(row, findsOneWidget);
    expect(
      find.descendant(of: row, matching: find.text('1 jegyzet')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row, matching: find.text('4 feladat · 3 nyitott')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row, matching: find.textContaining('Ma')),
      findsOneWidget,
    );
  });

  testWidgets('free csomagban legfeljebb 3 saját projekt', (tester) async {
    final db = await _seed();
    for (final id in ['p2', 'p3']) {
      await db.collection('projects').doc(id).set({
        'name': 'Projekt $id',
        'ownerId': 'u1',
        'members': ['u1'],
        'colorValue': 0xFF003049,
        'iconKey': 'folder',
        'createdAt': DateTime(2026, 1, 1),
      });
    }
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go(AppRoutes.projects);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Új projekt').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('proRequired')), findsOneWidget);
    expect(find.text('Pro funkció'), findsOneWidget);
  });

  Future<void> seedTeam(FakeFirebaseFirestore db) async {
    await db.doc('subscriptions/u1').set({
      'tier': 'free',
      'teams': {'team1': 'owner'},
      'teamTier': 'team',
    });
    await db.doc('teams/team1').set({
      'name': 'Alfa csapat',
      'ownerId': 'u1',
      'members': ['u1', 'u2'],
      'roles': {'u1': 'owner', 'u2': 'member'},
      'memberInfo': {
        'u1': {'name': 'Én', 'email': 'en@pelda.hu'},
        'u2': {'name': 'Kata', 'email': 'kata@pelda.hu'},
      },
      'seats': 2,
      'tier': 'team',
      'storageBytes': 0,
    });
  }

  testWidgets('csapat: tagok és szerepkörök a beállításokban', (tester) async {
    final db = await _seed();
    await seedTeam(db);
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go('/settings/team');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('teamName')), findsOneWidget);
    expect(find.text('Alfa csapat'), findsOneWidget);
    expect(find.byKey(const Key('teamMember-u2')), findsOneWidget);
    expect(find.text('Kata'), findsOneWidget);
    expect(find.byKey(const Key('teamInviteButton')), findsOneWidget);
    // A tulajdonos kezelheti a tagot (admin, eltávolítás).
    await tester.tap(find.byKey(const Key('teamMemberMenu-u2')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('teamMakeAdmin')), findsOneWidget);
    expect(find.byKey(const Key('teamRemoveMember')), findsOneWidget);
  });

  testWidgets('csapat nélkül: létrehozás gomb', (tester) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go('/settings/team');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('teamCreate')), findsOneWidget);
  });

  testWidgets('csapat nézetben az új projekt alapból csapatprojekt', (
    tester,
  ) async {
    final db = await _seed();
    await seedTeam(db);
    final container = await _pumpApp(tester, db);
    await container.read(projectScopeProvider.notifier).set('team1');
    container.read(appRouterProvider).go(AppRoutes.projects);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Új projekt').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('projectTeamSwitch')), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('projectEditorForm')),
        matching: find.byType(TextField),
      ),
      'Közös munka',
    );
    await tester.tap(find.text('Mentés'));
    await tester.pumpAndSettle();
    final created = (await db.collection('projects').get()).docs
        .where((d) => d.data()['name'] == 'Közös munka')
        .single;
    expect(created.data()['teamId'], 'team1');
  });

  testWidgets('oldalsáv: tagsági jelvény, nézetválasztó, megosztott jel', (
    tester,
  ) async {
    final db = await _seed();
    await seedTeam(db);
    await db.doc('projects/p1').update({
      'members': ['u1', 'u2'],
    });
    await _pumpApp(tester, db);
    await tester.pumpAndSettle();
    // Saját tier free → Free jelvény a név mellett.
    expect(
      find.descendant(
        of: find.byKey(const Key('navTierBadge')),
        matching: find.text('Free'),
      ),
      findsOneWidget,
    );
    // Megosztott projekt szürke jele a menüben.
    expect(find.byKey(const Key('navShared-p1')), findsOneWidget);
    // Nézetválasztó: saját projektek, alatta CSAPATOK csoport.
    await tester.tap(find.byKey(const Key('scopePickerButton')));
    await tester.pumpAndSettle();
    expect(find.text('CSAPATOK'), findsOneWidget);
    await tester.tap(find.byKey(const Key('scopeOption-team1')).last);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('scopePickerButton')),
        matching: find.text('Alfa csapat'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('oldalsáv: Pro jelvény', (tester) async {
    final db = await _seed();
    await db.doc('subscriptions/u1').set({
      'tier': 'pro',
      'tierUntil': DateTime.now().add(const Duration(days: 30)),
    });
    await _pumpApp(tester, db);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('navTierBadge')),
        matching: find.text('Pro'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('macOS: logó, név, jelvény és napi cél az ablak fejlécében', (
    tester,
  ) async {
    DesktopWindow.debugTitleBarOverride = true;
    addTearDown(() => DesktopWindow.debugTitleBarOverride = null);
    final db = await _seed();
    await db.doc('subscriptions/u1').set({
      'tier': 'pro',
      'tierUntil': DateTime.now().add(const Duration(days: 30)),
    });
    final container = await _pumpApp(tester, db);
    final router = container.read(appRouterProvider);
    router.go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();

    final bar = find.byKey(const Key('desktopTitleBar'));
    expect(bar, findsOneWidget);
    final barRect = tester.getRect(bar);
    expect(barRect.top, 0);
    expect(barRect.height, DesktopWindow.titleBarHeight);
    // Minden a fejlécben van, egyszer: logó, név, Pro jelvény, napi cél.
    for (final f in [
      find.byType(AppLogo),
      find.byKey(const Key('navTierBadge')),
      find.byKey(const Key('dailyGoal')),
    ]) {
      expect(f, findsOneWidget);
      expect(find.descendant(of: bar, matching: f), findsOneWidget);
    }
    expect(
      find.descendant(of: bar, matching: find.text('Plotlane')),
      findsOneWidget,
    );
    // Az ablak gombjai után térköz, a számláló jobbra.
    expect(
      tester.getTopLeft(find.byType(AppLogo)).dx,
      DesktopWindow.trafficLightsInset,
    );
    expect(
      tester.getTopRight(find.byKey(const Key('dailyGoal'))).dx,
      barRect.right - 16,
    );
    // A fejléc háttere az app háttere.
    final material = tester.widget<Material>(bar);
    final context = tester.element(bar);
    expect(material.color, Theme.of(context).scaffoldBackgroundColor);
    // A tartalom a fejléc alatt kezdődik.
    expect(
      tester.getTopLeft(find.byType(AppBar).first).dy,
      DesktopWindow.titleBarHeight,
    );
    // A jelvény az előfizetés oldalra visz.
    await tester.tap(find.byKey(const Key('navTierBadge')));
    await tester.pumpAndSettle();
    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      AppRoutes.settingsSubscription,
    );
  });

  testWidgets('privát jegyzet közös projektben (Team)', (tester) async {
    final db = await _seed();
    await seedTeam(db);
    await db.doc('projects/p1').update({
      'members': ['u1', 'u2'],
      'teamId': 'team1',
      'ownerTier': 'team',
    });
    await db.doc('notes/n1').update({
      'access': ['u1', 'u2'],
      'createdBy': 'u1',
    });
    final container = await _pumpApp(tester, db);
    container
        .read(appRouterProvider)
        .go(AppRoutes.projectSection('p1', ProjectSection.notes));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('noteMenu-n1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('notePrivate')));
    await tester.pumpAndSettle();
    final n1 = (await db.doc('notes/n1').get()).data()!;
    expect(n1['private'], isTrue);
    expect(n1['access'], ['u1']);
    expect(find.byKey(const Key('notePrivateIcon-n1')), findsOneWidget);
  });

  testWidgets('privát jegyzet free csomagban Team funkció', (tester) async {
    final db = await _seed();
    await db.doc('projects/p1').update({
      'members': ['u1', 'u2'],
    });
    await db.doc('notes/n1').update({
      'access': ['u1', 'u2'],
      'createdBy': 'u1',
    });
    final container = await _pumpApp(tester, db);
    container
        .read(appRouterProvider)
        .go(AppRoutes.projectSection('p1', ProjectSection.notes));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('noteMenu-n1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('notePrivate')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('proRequired')), findsOneWidget);
    expect((await db.doc('notes/n1').get()).data()!['private'], isNull);
  });

  testWidgets('csak olvasható projekt: sáv, nincs új feladat gomb', (
    tester,
  ) async {
    final db = await _seed();
    await db.doc('projects/p1').update({'readOnly': true});
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('projectReadOnlyBanner')), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);
  });

  testWidgets('csapatválasztó: személyes vagy csapat projektjei', (
    tester,
  ) async {
    final db = await _seed();
    await seedTeam(db);
    await db.doc('projects/tp1').set({
      'ownerId': 'u2',
      'members': ['u1', 'u2'],
      'name': 'Csapatmunka',
      'colorValue': 0xFF003049,
      'iconKey': 'folder',
      'teamId': 'team1',
      'ownerTier': 'team',
      'createdAt': DateTime(2026, 1, 2),
    });
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go(AppRoutes.projects);
    await tester.pumpAndSettle();
    final sidebar = find.byType(AppSidebar);
    expect(
      find.descendant(of: sidebar, matching: find.text('Otthon')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sidebar, matching: find.text('Csapatmunka')),
      findsNothing,
    );
    await container.read(projectScopeProvider.notifier).set('team1');
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: sidebar, matching: find.text('Csapatmunka')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sidebar, matching: find.text('Otthon')),
      findsNothing,
    );
  });

  testWidgets('csapat: elfogyott hely, meghívás helyett helynövelés', (
    tester,
  ) async {
    final db = await _seed();
    await seedTeam(db);
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go('/settings/team');
    await tester.pumpAndSettle();
    expect(find.text('2 / 2 fizetett hely foglalt'), findsOneWidget);
    await tester.tap(find.byKey(const Key('teamInviteButton')));
    await tester.pumpAndSettle();
    expect(find.text('Nincs szabad hely'), findsOneWidget);
    await tester.tap(find.text('Helyek módosítása').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('teamSeatsValue')), findsOneWidget);
    expect(find.text('2'), findsWidgets);
    await tester.tap(find.byKey(const Key('teamSeatsPlus')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('teamSeatsValue'))).data,
      '3',
    );
  });

  testWidgets('csapat: élő előfizetésnél a helynövelés kétszer megerősítendő', (
    tester,
  ) async {
    final db = await _seed();
    await seedTeam(db);
    await db.doc('teams/team1').update({
      'paddleStatus': 'active',
      'paddleSubscriptionId': 'sub_1',
      'paddlePriceId': 'pri_1',
    });
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go('/settings/team');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Helyek módosítása').first);
    await tester.tap(find.text('Helyek módosítása').first);
    await tester.pumpAndSettle();
    // Változatlan helyszámnál nincs számlázási figyelmeztetés.
    expect(find.byKey(const Key('teamSeatsBillingWarning')), findsNothing);
    await tester.tap(find.byKey(const Key('teamSeatsPlus')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('teamSeatsBillingWarning')), findsOneWidget);
    expect(find.textContaining('automatikusan módosítja'), findsOneWidget);
    await tester.tap(find.byKey(const Key('teamSeatsSave')));
    await tester.pumpAndSettle();
    // Második lépés: külön megerősítés.
    expect(find.text('Módosítod az előfizetést?'), findsOneWidget);
    await tester.tap(find.text('Mégse'));
    await tester.pumpAndSettle();
    expect(find.text('Módosítod az előfizetést?'), findsNothing);
    expect((await db.doc('teams/team1').get()).data()!['seats'], 2);
  });

  testWidgets(
    'csapat: több csapatnál a létrehozás gomb a választóval egy magas',
    (tester) async {
      final db = await _seed();
      await seedTeam(db);
      await db.doc('teams/team2').set({
        'name': 'Béta csapat',
        'ownerId': 'u1',
        'members': ['u1'],
        'roles': {'u1': 'owner'},
        'memberInfo': {
          'u1': {'name': 'Én', 'email': 'en@pelda.hu'},
        },
        'seats': 2,
        'tier': 'free',
        'storageBytes': 0,
      });
      await db.doc('subscriptions/u1').update({
        'teams': {'team1': 'owner', 'team2': 'owner'},
      });
      final container = await _pumpApp(tester, db);
      container.read(appRouterProvider).go('/settings/team');
      await tester.pumpAndSettle();
      final picker = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('teamPicker-'),
      );
      expect(picker, findsOneWidget);
      expect(
        tester.getSize(find.byKey(const Key('teamCreateAnother'))).height,
        tester.getSize(picker).height,
      );
    },
  );

  testWidgets('csapat: a tulajdonos csak átadás után léphet ki', (
    tester,
  ) async {
    final db = await _seed();
    await seedTeam(db);
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go('/settings/team');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('teamLeave')));
    await tester.tap(find.byKey(const Key('teamLeave')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Tulajdonosként nem léphetsz ki'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('messageDialogOk')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('teamMemberMenu-u2')));
    await tester.tap(find.byKey(const Key('teamMemberMenu-u2')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('teamTransferOwner')), findsOneWidget);
  });

  testWidgets('vendégkorlát fölötti vendégnek csak olvasható', (tester) async {
    final db = await _seed();
    await db.doc('projects/p1').update({
      'ownerId': 'u9',
      'members': ['u9', 'u1'],
      'readOnlyMembers': ['u1'],
    });
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('projectReadOnlyBanner')), findsOneWidget);
    expect(find.textContaining('kevesebb vendéget enged'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);
  });

  testWidgets('fióktörlés élő előfizetéssel: előbb le kell mondani', (
    tester,
  ) async {
    final db = await _seed();
    await db.doc('subscriptions/u1').set({
      'tier': 'pro',
      'source': 'paddle',
      'paddleStatus': 'active',
    });
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go('/settings/profile');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('profileDeleteAccount')));
    await tester.tap(find.byKey(const Key('profileDeleteAccount')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Élő előfizetésed van'), findsOneWidget);
  });

  testWidgets('volt Pro: nincs próba gomb', (tester) async {
    final db = await _seed();
    await db.doc('subscriptions/u1').set({'tier': 'free', 'proEver': true});
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go('/settings/subscription');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('subscriptionStartTrial')), findsNothing);
  });

  testWidgets('időkimutatás exportja free csomagban Pro funkció', (
    tester,
  ) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go(AppRoutes.timeReport);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('timeReportExport')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('proRequired')), findsOneWidget);
  });

  testWidgets('projekt archiválása megerősítéssel, visszaállítás alulról', (
    tester,
  ) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();
    // A fogaskerék a projekt beállításaira visz, ott van az archiválás.
    await tester.tap(find.byKey(const Key('projectSettings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('projectArchiveToggle')));
    await tester.pumpAndSettle();
    // Megerősítés, figyelmeztetés a nyitott feladatokra.
    expect(find.textContaining('3 nyitott feladat'), findsOneWidget);
    await tester.tap(find.text('Mégse'));
    await tester.pumpAndSettle();
    expect((await db.doc('projects/p1').get()).data()!['archived'], isFalse);
    await tester.tap(find.byKey(const Key('projectArchiveToggle')));
    await tester.pumpAndSettle();
    // A név begépelése nélkül nem archiválható.
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('archiveConfirm')))
          .onPressed,
      isNull,
    );
    await tester.enterText(
      find.byKey(const Key('archiveConfirmName')),
      'Otthon',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('archiveConfirm')));
    await tester.pumpAndSettle();
    expect((await db.doc('projects/p1').get()).data()!['archived'], isTrue);
    // A projektlista alján, lenyitva látszik és visszaállítható.
    expect(find.byKey(const Key('projectRow-p1')), findsNothing);
    await tester.tap(find.byKey(const Key('archivedProjectsToggle')));
    await tester.pumpAndSettle();
    final row = find.byKey(const Key('projectRow-p1'));
    expect(row, findsOneWidget);
    // A fogaskerék a beállításokra visz, ott állítható vissza.
    await tester.tap(find.byKey(const Key('projectSettings-p1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('projectArchiveToggle')));
    await tester.pumpAndSettle();
    expect((await db.doc('projects/p1').get()).data()!['archived'], isFalse);
  });

  testWidgets('egyedi URL-ek: projekt, jegyzet, feladat, régi címek', (
    tester,
  ) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db);
    final router = container.read(appRouterProvider);
    String path() => router.routerDelegate.currentConfiguration.uri.path;
    expect(AppRoutes.project('p1'), '/project/p1');
    expect(AppRoutes.note('p1', 'n1'), '/project/p1/note/n1');
    expect(
      AppRoutes.projectSection('p1', ProjectSection.tasks, tag: 'bolt'),
      '/project/p1/tasks?tag=bolt',
    );
    // Régi könyvjelző átirányul.
    router.go('/projects/p1');
    await tester.pumpAndSettle();
    expect(path(), '/project/p1');
    expect(find.text('Tej'), findsOneWidget);
    // A feladat címe a helyén nyitja meg az adatlapot.
    router.go(AppRoutes.task('t2'));
    await tester.pumpAndSettle();
    expect(find.byType(TaskEditorSheet), findsOneWidget);
    expect(find.text('Kenyér'), findsWidgets);
    // A fejléc vissza gombja a feladat projektjének feladataira visz.
    await tester.tap(find.byKey(const Key('breadcrumbBack')));
    await tester.pumpAndSettle();
    expect(find.byType(TaskEditorSheet), findsNothing);
    expect(path(), '/project/p1/tasks');
    // Nem létező feladat.
    router.go(AppRoutes.task('nincs'));
    await tester.pumpAndSettle();
    expect(find.text('Ez a feladat már nem létezik.'), findsOneWidget);
  });

  testWidgets('főoldal: sürgős, mai, majd projektenként a nyitott feladatok', (
    tester,
  ) async {
    final db = await _seed();
    await _pumpApp(tester, db);
    double y(String text) => tester.getTopLeft(find.text(text).first).dy;
    // Kenyér sürgős, a többi nyitott feladat a projekt (Otthon) alatt, a
    // projekt nélküli a gyors listában.
    expect(find.text('Sürgős'), findsOneWidget);
    expect(find.byKey(const Key('Otthon-t1')), findsOneWidget);
    expect(find.byKey(const Key('Otthon-t4')), findsOneWidget);
    expect(find.byKey(const Key('Otthon-t2')), findsNothing);
    expect(y('Sürgős'), lessThan(y('Tej')));
    expect(y('Tej'), lessThan(y('Postára menni')));
  });

  testWidgets('csatolmány: látszik, megnyitható, eltávolítva törlődik', (
    tester,
  ) async {
    final db = await _seed();
    await db.doc('tasks/t1').update({
      'attachments': [
        {
          'id': 'a1',
          'name': 'terv.pdf',
          'size': 1536000,
          'path': 'users/u1/tasks/t1/a1-terv.pdf',
          'contentType': 'application/pdf',
        },
      ],
    });
    final files = _FakeAttachmentStore();
    final container = await _pumpApp(
      tester,
      db,
      overrides: [attachmentStoreProvider.overrideWithValue(files)],
    );
    container.read(appRouterProvider).go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('attachmentsMeta-t1')), findsOneWidget);
    await tester.tap(find.text('Tej'));
    await tester.pumpAndSettle();
    final attachment = find.byKey(const Key('attachment-a1'));
    await tester.scrollUntilVisible(
      attachment,
      200,
      scrollable: _editorScrollable(),
    );
    expect(find.text('terv.pdf'), findsOneWidget);
    expect(find.text('1,5 MB'), findsOneWidget);
    await tester.tap(find.byKey(const Key('attachmentRemove-a1')));
    await tester.pumpAndSettle();
    expect(find.text('terv.pdf'), findsNothing);
    // Mentés nélkül nem törlődik; mentéskor igen.
    expect(files.deleted, isEmpty);
    await _saveTask(tester);
    await tester.pumpAndSettle();
    expect(files.deleted, ['users/u1/tasks/t1/a1-terv.pdf']);
    final raw = (await db.doc('tasks/t1').get()).data()!;
    expect(raw['attachments'], isEmpty);
  });

  testWidgets('csatolmány: keretre húzott fájlok feltöltődnek', (tester) async {
    final db = await _seed();
    // Csatolni csak fizetős csomaggal lehet.
    await db.doc('subscriptions/u1').set({'tier': 'pro'});
    final files = _FakeAttachmentStore();
    final container = await _pumpApp(
      tester,
      db,
      overrides: [attachmentStoreProvider.overrideWithValue(files)],
    );
    container.read(appRouterProvider).go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tej'));
    await tester.pumpAndSettle();
    final zone = find.byKey(const Key('taskAttachDropZone'));
    await tester.scrollUntilVisible(zone, 200, scrollable: _editorScrollable());
    expect(find.text('Tallózás'), findsOneWidget);
    PendingAttachment file(String name, int size) =>
        PendingAttachment(name, () async => size, () async => Uint8List(size));
    tester.widget<AttachmentsSection>(find.byType(AttachmentsSection)).onDrop([
      file('kep.png', 2048),
      file('nagy.zip', TierLimits.pro.maxFileBytes + 1),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('kep.png'), findsOneWidget);
    expect(find.text('nagy.zip'), findsNothing);
    expect(find.byKey(const Key('taskAttachError')), findsOneWidget);
    expect(files.uploaded, hasLength(1));
    expect(files.uploaded.single, endsWith('-kep.png'));
    await _saveTask(tester);
    await tester.pumpAndSettle();
    final raw = (await db.doc('tasks/t1').get()).data()!;
    expect((raw['attachments'] as List).single['name'], 'kep.png');
  });

  test(
    'csatolmány: a csomag fájlméret-korlátja fölött nem tölthető fel',
    () async {
      final files = _FakeAttachmentStore();
      final container = ProviderContainer(
        overrides: [
          attachmentStoreProvider.overrideWithValue(files),
          currentUidProvider.overrideWithValue('u1'),
        ],
      );
      addTearDown(container.dispose);
      final actions = container.read(attachmentActionsProvider);
      final ok = await actions.upload(
        taskId: 't1',
        name: 'kép.png',
        bytes: Uint8List(1024),
        billTo: 'u1',
        maxBytes: TierLimits.pro.maxFileBytes,
      );
      expect(ok.path, startsWith('users/u1/tasks/t1/'));
      expect(ok.contentType, 'image/png');
      expect(files.uploaded, [ok.path]);
      expect(files.metadata[ok.path], {'billTo': 'u1'});
      expect(
        () => actions.upload(
          taskId: 't1',
          name: 'nagy.zip',
          bytes: Uint8List(TierLimits.pro.maxFileBytes + 1),
          billTo: 'u1',
          maxBytes: TierLimits.pro.maxFileBytes,
        ),
        throwsA(isA<AttachmentTooLarge>()),
      );
    },
  );

  for (final (id, label) in [('t1', 'projekt'), ('t5', 'gyorslista')]) {
    for (final size in [const Size(1280, 800), const Size(400, 800)]) {
      for (final platform in [TargetPlatform.android, TargetPlatform.macOS]) {
        testWidgets('adatlap: az állapotsor minden eleme egyforma magas '
            '($label, ${size.width.toInt()} px, ${platform.name})', (
          tester,
        ) async {
          debugDefaultTargetPlatformOverride = platform;
          try {
            final db = await _seed();
            final container = await _pumpApp(tester, db, size: size);
            container.read(appRouterProvider).go(AppRoutes.task(id));
            await tester.pumpAndSettle();
            double height(Key key) => tester.getSize(find.byKey(key)).height;
            const h = taskStatusBarHeight;
            expect(height(const Key('taskComplete')), h);
            expect(height(const Key('taskClose')), h);
            if (id == 't1' && size.width > 900) {
              expect(height(const Key('taskState')), h);
            }
            if (size.width > 900) {
              // A Mentés az állapotsor jobb szélén (nem középen).
              final save = find.byKey(const Key('taskSave'));
              expect(height(const Key('taskSave')), h);
              final bar = tester.getRect(
                find.ancestor(of: save, matching: find.byType(SizedBox)).first,
              );
              expect(tester.getRect(save).right, closeTo(bar.right, 1));
            }
            final done = find.byKey(const Key('taskComplete'));
            await tester.ensureVisible(done);
            await tester.tap(done);
            await tester.pumpAndSettle();
            expect(height(const Key('taskReopen')), h);
            expect(height(const Key('taskStatusChip')), h);
          } finally {
            debugDefaultTargetPlatformOverride = null;
          }
        });
      }
    }
  }

  for (final phone in [false, true]) {
    testWidgets('ráfordított idő: rögzítés az adatlapon, havi kimutatás '
        '(${phone ? 'telefon' : 'desktop'})', (tester) async {
      final db = await _seed();
      final container = await _pumpApp(
        tester,
        db,
        size: phone ? const Size(400, 800) : const Size(1280, 800),
      );
      container.read(appRouterProvider).go(AppRoutes.task('t1'));
      await tester.pumpAndSettle();
      final log = find.byKey(const Key('taskLogTime'));
      await tester.scrollUntilVisible(
        log,
        200,
        scrollable: _editorScrollable(),
      );
      expect(find.text('Még nincs rögzített idő.'), findsOneWidget);
      await tester.tap(log);
      await tester.pumpAndSettle();
      // Telefonon alsó lap, széles képernyőn párbeszédablak.
      expect(find.byType(BottomSheet), phone ? findsOneWidget : findsNothing);
      // Érvénytelen időtartam: hibaüzenet, nem ment.
      await tester.enterText(find.byKey(const Key('timeDurationField')), 'x');
      await tester.tap(find.byKey(const Key('timeSave')));
      await tester.pumpAndSettle();
      expect(
        find.text('Adj meg 1 perc és 24 óra közötti időt'),
        findsOneWidget,
      );
      await tester.enterText(
        find.byKey(const Key('timeDurationField')),
        '1:30',
      );
      await tester.enterText(
        find.byKey(const Key('timeNoteField')),
        'Bevásárlás',
      );
      await tester.tap(find.byKey(const Key('timeSave')));
      await tester.pumpAndSettle();
      expect(find.text('Ráfordított idő · 1 ó 30 p'), findsOneWidget);
      expect(find.text('Bevásárlás'), findsWidgets);
      final raw = (await db.doc('tasks/t1').get()).data()!;
      expect(raw['timeEntries'], hasLength(1));
      expect((raw['timeEntries'] as List).first['minutes'], 90);
      expect((raw['timeEntries'] as List).first['uid'], 'u1');

      container.read(appRouterProvider).go(AppRoutes.timeReport);
      await tester.pumpAndSettle();
      final total = tester.widget<Text>(
        find.byKey(const Key('timeReportTotal')),
      );
      expect(total.data, '1 ó 30 p');
      expect(find.byKey(const Key('timeReportTask-t1')), findsOneWidget);
      // Az előző hónapban nincs rögzített idő.
      await tester.tap(find.byKey(const Key('timeReportPrev')));
      await tester.pumpAndSettle();
      expect(
        find.text('Ebben a hónapban nincs rögzített idő.'),
        findsOneWidget,
      );
    });
  }

  // --- Release-ek és roadmap -------------------------------------------

  Future<void> seedRelease(
    FakeFirebaseFirestore db,
    String id,
    String name, {
    DateTime? target,
    String status = 'planned',
  }) => db.doc('releases/$id').set({
    'projectId': 'p1',
    'access': ['u1'],
    'name': name,
    'status': status,
    'targetDate': target,
    'attachments': <Object>[],
    'createdAt': DateTime.now(),
  });

  Finder navLock(String section) => find.descendant(
    of: find.byKey(Key('navSection-$section')),
    matching: find.byIcon(Icons.lock_outline),
  );

  testWidgets('release nézet: Pro nélkül lakat és tájékoztató', (tester) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();
    // A menüben lakat a release-ek és a roadmap mellett.
    expect(navLock('releases'), findsOneWidget);
    expect(navLock('roadmap'), findsOneWidget);
    expect(navLock('tasks'), findsNothing);
    await tester.tap(find.byKey(const Key('navSection-releases')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('projectSectionLocked')), findsOneWidget);
    expect(find.byKey(const Key('releaseBoard')), findsNothing);
    await tester.tap(find.text('Részletek'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('proRequired')), findsOneWidget);
  });

  testWidgets('release nézet: új release, áthúzás, haladás, elrejtés', (
    tester,
  ) async {
    final db = await _seed();
    await db.doc('subscriptions/u1').set({'tier': 'pro'});
    await seedRelease(db, 'r0', 'v0.9', status: 'released');
    await seedRelease(db, 'r1', 'v0.8');
    await db.doc('tasks/t1').update({'releaseId': 'r1'});
    // Magas ablak: a release-ek és a Backlog egyszerre látszanak.
    final container = await _pumpApp(tester, db, size: const Size(1280, 1600));
    final releases = AppRoutes.projectSection('p1', ProjectSection.releases);
    container.read(appRouterProvider).go(AppRoutes.project('p1'));
    await tester.pumpAndSettle();
    expect(navLock('releases'), findsNothing);
    await tester.tap(find.byKey(const Key('navSection-releases')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('releaseBoard')), findsOneWidget);
    // Nincs Backlog lista; a release nélküli feladatok nem látszanak.
    expect(find.byKey(const Key('releaseBacklog')), findsNothing);
    expect(find.text('Kenyér'), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const Key('releaseSection-r1')),
        matching: find.text('Tej'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('releaseNew')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('releaseNameField')), 'v1.0');
    await tester.tap(find.byKey(const Key('releaseCreate')));
    await tester.pumpAndSettle();
    // Létrehozás után az adatlap nyílik.
    expect(find.byKey(const Key('releaseProperties')), findsOneWidget);
    final created = (await db.collection('releases').get()).docs
        .where((d) => d.data()['name'] == 'v1.0')
        .single;
    expect(created.data()['access'], ['u1']);
    container.read(appRouterProvider).go(releases);
    await tester.pumpAndSettle();
    final section = find.byKey(Key('releaseSection-${created.id}'));
    expect(section, findsOneWidget);

    // Áthúzás egy másik release-be.
    final from = tester.getCenter(find.text('Tej'));
    final g = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 50));
    await g.moveBy(const Offset(20, 0));
    await tester.pump();
    await g.moveTo(tester.getCenter(section));
    await tester.pump();
    await g.up();
    await tester.pumpAndSettle();
    expect((await db.doc('tasks/t1').get()).data()!['releaseId'], created.id);
    expect(
      find.descendant(of: section, matching: find.text('Tej')),
      findsOneWidget,
    );
    expect(find.text('0/1 kész (0%)'), findsOneWidget);

    // A kiadott release elrejthető.
    expect(find.byKey(const Key('releaseSection-r0')), findsOneWidget);
    await tester.tap(find.byKey(const Key('hideReleasedToggle')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('releaseSection-r0')), findsNothing);
  });

  testWidgets('release adatlap: mentés, állapot, dokumentum, feladat', (
    tester,
  ) async {
    final db = await _seed();
    await db.doc('subscriptions/u1').set({'tier': 'pro'});
    await seedRelease(db, 'r1', 'v1.0', target: DateTime(2030, 1, 15));
    await db.doc('tasks/t1').update({'releaseId': 'r1'});
    final files = _FakeAttachmentStore();
    final container = await _pumpApp(
      tester,
      db,
      overrides: [attachmentStoreProvider.overrideWithValue(files)],
    );
    container.read(appRouterProvider).go(AppRoutes.release('p1', 'r1'));
    await tester.pumpAndSettle();
    expect(find.text('Tej'), findsOneWidget);
    expect(find.byKey(const Key('releaseDetailProgress')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('releaseNameField')), 'v1.1');
    tester.widget<AttachmentsSection>(find.byType(AttachmentsSection)).onDrop([
      PendingAttachment(
        'spec.pdf',
        () async => 100,
        () async => Uint8List(100),
      ),
    ]);
    await tester.pumpAndSettle();
    expect(files.uploaded.single, startsWith('users/u1/releases/r1/'));
    expect(files.metadata.values.single['billTo'], 'u1');
    final save = find.byKey(const Key('releaseSave'));
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    var raw = (await db.doc('releases/r1').get()).data()!;
    expect(raw['name'], 'v1.1');
    expect((raw['attachments'] as List).single['name'], 'spec.pdf');

    // Az állapot azonnal mentődik.
    final status = find.byKey(const Key('releaseStatus'));
    await tester.ensureVisible(status);
    await tester.pumpAndSettle();
    await tester.tap(status);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kiadásra kész').last);
    await tester.pumpAndSettle();
    raw = (await db.doc('releases/r1').get()).data()!;
    expect(raw['status'], 'readyToRelease');
    // A választóban a „Kiadásra kész” a „Folyamatban” előtt.
    await tester.tap(status);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Kiadásra kész').last).dy,
      lessThan(tester.getTopLeft(find.text('Folyamatban').last).dy),
    );
    await tester.tap(find.text('Kiadásra kész').last);
    await tester.pumpAndSettle();
    await tester.tap(status);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kiadva').last);
    await tester.pumpAndSettle();
    raw = (await db.doc('releases/r1').get()).data()!;
    expect(raw['status'], 'released');

    // Feladat kivétele a release-ből: kuka ikon, megerősítés után.
    final remove = find.byKey(const Key('releaseRemoveTask-t1'));
    await tester.ensureVisible(remove);
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: remove, matching: find.byIcon(Icons.delete_outline)),
      findsOneWidget,
    );
    await tester.tap(remove);
    await tester.pumpAndSettle();
    expect(find.text('Feladat eltávolítása'), findsOneWidget);
    await tester.tap(find.text('Eltávolítás').last);
    await tester.pumpAndSettle();
    expect((await db.doc('tasks/t1').get()).data()!['releaseId'], isNull);

    // Meglévő feladat hozzáadása (desktopon párbeszédablakban, hiba nélkül).
    final add = find.byKey(const Key('releaseAddTask'));
    await tester.ensureVisible(add);
    await tester.pumpAndSettle();
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('releaseAddTaskSheet')), findsOneWidget);
    // Szöveges kereső a feladatokra.
    await tester.enterText(
      find.byKey(const Key('releaseAddTaskSearch')),
      'keny',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('releaseAddTask-t4')), findsNothing);
    await tester.tap(find.byKey(const Key('releaseAddTask-t2')));
    await tester.pumpAndSettle();
    expect((await db.doc('tasks/t2').get()).data()!['releaseId'], 'r1');
  });

  testWidgets('release adatlap Pro nélkül: csak olvasható', (tester) async {
    final db = await _seed();
    await seedRelease(db, 'r1', 'v1.0');
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go(AppRoutes.release('p1', 'r1'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('releaseProBanner')), findsOneWidget);
    expect(find.byKey(const Key('releaseLocked')), findsWidgets);
  });

  testWidgets('feladat adatlapján release választó', (tester) async {
    final db = await _seed();
    await db.doc('subscriptions/u1').set({'tier': 'pro'});
    await seedRelease(db, 'r1', 'v1.0');
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go(AppRoutes.task('t1'));
    await tester.pumpAndSettle();
    final field = find.byKey(const Key('taskRelease'));
    await tester.scrollUntilVisible(
      field,
      200,
      scrollable: _editorScrollable(),
    );
    await tester.pumpAndSettle();
    await tester.tap(field);
    await tester.pumpAndSettle();
    await tester.tap(find.text('v1.0').last);
    await tester.pumpAndSettle();
    await _saveTask(tester);
    await tester.pumpAndSettle();
    expect((await db.doc('tasks/t1').get()).data()!['releaseId'], 'r1');
  });

  testWidgets('roadmap: idővonal, kattintásra a release adatlapja', (
    tester,
  ) async {
    final db = await _seed();
    await db.doc('subscriptions/u1').set({'tier': 'pro'});
    final now = DateTime.now();
    await seedRelease(
      db,
      'r1',
      'Régi',
      target: now.subtract(const Duration(days: 20)),
    );
    await seedRelease(
      db,
      'r2',
      'Új',
      target: now.add(const Duration(days: 40)),
    );
    await seedRelease(db, 'r3', 'Valamikor');
    final container = await _pumpApp(tester, db);
    // Az összesített roadmap már nincs a menüben, de a címe él.
    container.read(appRouterProvider).go(AppRoutes.roadmap);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('roadmapTimeline')), findsOneWidget);
    expect(find.byKey(const Key('roadmapLane-p1')), findsOneWidget);
    expect(find.byKey(const Key('roadmapItem-r1')), findsOneWidget);
    expect(find.byKey(const Key('roadmapItem-r2')), findsOneWidget);
    expect(find.byKey(const Key('roadmapUndated-r3')), findsOneWidget);
    // Negyedéves skálán is.
    await tester.tap(find.text('Negyedévek'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('roadmapItem-r2')), findsOneWidget);
    await tester.tap(find.byKey(const Key('roadmapItem-r2')));
    await tester.pumpAndSettle();
    expect(
      container
          .read(appRouterProvider)
          .routerDelegate
          .currentConfiguration
          .uri
          .path,
      AppRoutes.release('p1', 'r2'),
    );
  });

  testWidgets('roadmap telefonon: függőleges lista, lejárt pirossal', (
    tester,
  ) async {
    final db = await _seed();
    await db.doc('subscriptions/u1').set({'tier': 'pro'});
    await seedRelease(
      db,
      'r1',
      'Régi',
      target: DateTime.now().subtract(const Duration(days: 20)),
    );
    await seedRelease(
      db,
      'r2',
      'Következő',
      target: DateTime.now().add(const Duration(days: 60)),
    );
    final container = await _pumpApp(tester, db, size: const Size(390, 844));
    container.read(appRouterProvider).go(AppRoutes.roadmap);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('roadmapList')), findsOneWidget);
    expect(find.byKey(const Key('roadmapTimeline')), findsNothing);
    expect(find.byKey(const Key('releaseOverdue-r1')), findsOneWidget);
    // A projekt roadmapje telefonon is elérhető.
    container
        .read(appRouterProvider)
        .go(AppRoutes.projectSection('p1', ProjectSection.roadmap));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('roadmapList')), findsOneWidget);
    // A legkésőbbi release legfelül.
    expect(
      tester.getTopLeft(find.text('Következő')).dy,
      lessThan(tester.getTopLeft(find.text('Régi')).dy),
    );
  });

  testWidgets('összesített roadmap Pro nélkül: tájékoztató', (tester) async {
    final db = await _seed();
    final container = await _pumpApp(tester, db);
    container.read(appRouterProvider).go(AppRoutes.roadmap);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('roadmapProOnly')), findsOneWidget);
  });
}

/// A megnyitott jegyzet szövege.
String _noteText(WidgetTester tester) => tester
    .widget<quill.QuillEditor>(find.byKey(const Key('noteEditor')))
    .controller
    .document
    .toPlainText();

/// Zárolt jegyzet a tesztekhez: a tartalom a kulccsal titkosítva.
Future<void> _lockNote(
  FakeFirebaseFirestore db,
  String id,
  String password,
  Uint8List key,
) async {
  final ref = db.doc('notes/$id');
  final content = (await ref.get()).data()!['content'] as String;
  await ref.update({
    'lock': (await NoteLock.wrap(password, key)).toMap(),
    'content': null,
    'preview': '',
    'enc': NoteCrypto.seal(key, utf8.encode(content), aad: 'note:$id').toMap(),
  });
}

class _FakeKeyStore implements NoteKeyStore {
  final values = <String, Uint8List>{};
  final synced = <String>{};

  @override
  bool get canSync => true;

  @override
  Future<Uint8List?> read(String listId) async => values[listId];

  @override
  Future<bool> isSynced(String listId) async => synced.contains(listId);

  @override
  Future<void> save(String listId, Uint8List key, {bool sync = false}) async {
    values[listId] = key;
    sync ? synced.add(listId) : synced.remove(listId);
  }

  @override
  Future<void> delete(String listId) async {
    values.remove(listId);
    synced.remove(listId);
  }
}

class _FakeBiometrics implements BiometricGate {
  @override
  Future<bool> available() async => true;

  @override
  Future<bool> authenticate(String reason) async => true;
}

class _FakeAttachmentStore implements AttachmentStore {
  final uploaded = <String>[];
  final deleted = <String>[];
  final metadata = <String, Map<String, String>>{};

  @override
  Future<void> upload(
    String path,
    Uint8List data, {
    String? contentType,
    Map<String, String> metadata = const {},
  }) async {
    uploaded.add(path);
    this.metadata[path] = metadata;
  }

  @override
  Future<String> downloadUrl(String path) async => 'https://example.com/$path';

  @override
  Future<void> delete(String path) async => deleted.add(path);
}

class _FakeResetService implements NoteResetService {
  String? confirmedCode;
  final escrowed = <String, Uint8List>{};

  @override
  Future<void> escrow(String listId, Uint8List? key) async {
    if (key == null) {
      escrowed.remove(listId);
    } else {
      escrowed[listId] = key;
    }
  }

  @override
  Future<String> requestCode(String listId) async => 'go**@example.com';

  @override
  Future<Uint8List?> confirm(String listId, String code) async {
    confirmedCode = code;
    return escrowed[listId];
  }
}

Finder _editorScrollable() => find
    .descendant(
      of: find.byKey(const Key('taskEditorList')),
      matching: find.byType(Scrollable),
    )
    .first;
