// Design előnézet: flutter test tool/design_preview/preview_test.dart --update-goldens
// A képek a build/design_preview mappába kerülnek (nincs verziókezelve).
// ignore_for_file: invalid_use_of_visible_for_testing_member, unused_element

// Store képernyőképek generálása valódi app UI-ból, mintaadatokkal.
//
//   flutter test tool/store_screenshots/store_screenshots_test.dart --update-goldens
//   python3 tool/store_screenshots/compose.py
//
// A nyers képek: store/screenshots/raw/<nyelv>/<eszköz>/NN_nev.png
// Részletek: docs/branding.md
import 'dart:convert';
import 'dart:io';

import 'package:alpha_todo/app.dart';
import 'package:alpha_todo/core/providers/firebase_providers.dart';
import 'package:alpha_todo/core/router/app_router.dart';
import 'package:alpha_todo/core/settings/app_preferences.dart';
import 'package:alpha_todo/features/notifications/application/notifications_providers.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_kit/firebase_kit.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _fontDir = 'tool/store_screenshots/fonts';

Future<void> _loadFonts() async {
  final inter = [
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold'])
      File('$_fontDir/Inter-$w.otf').readAsBytesSync(),
  ];
  // Az Inter áll legközelebb a rendszerfontokhoz (SF / Roboto).
  for (final family in [
    'Roboto',
    '.AppleSystemUIFont',
    'CupertinoSystemText',
    'CupertinoSystemDisplay',
  ]) {
    final loader = FontLoader(family);
    for (final bytes in inter) {
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }
  final poppins = FontLoader('Poppins');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    final b = File('assets/fonts/Poppins-$w.ttf').readAsBytesSync();
    poppins.addFont(Future.value(ByteData.view(b.buffer)));
  }
  await poppins.load();
  final root = Platform.environment['FLUTTER_ROOT']!;
  final icons = FontLoader('MaterialIcons')
    ..addFont(
      Future.value(
        ByteData.view(
          File(
            '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
          ).readAsBytesSync().buffer,
        ),
      ),
    );
  await icons.load();
}

class _Device {
  const _Device(this.name, this.size, this.ratio, this.platform);
  final String name;
  final Size size; // logikai méret
  final double ratio;
  final TargetPlatform platform;
}

const _devices = [
  _Device('phone', Size(390, 844), 2, TargetPlatform.iOS),
  _Device('mac', Size(1280, 800), 1, TargetPlatform.macOS),
  _Device('phone_dark', Size(390, 844), 2, TargetPlatform.iOS),
];
const _unused = [
  _Device('iphone_6.7', Size(430, 932), 3, TargetPlatform.iOS), // 1290x2796
  _Device('ipad_12.9', Size(1024, 1366), 2, TargetPlatform.iOS), // 2048x2732
  _Device('mac', Size(1440, 900), 2, TargetPlatform.macOS), // 2880x1800
  _Device(
    'android_phone',
    Size(360, 640),
    3,
    TargetPlatform.android,
  ), // 1080x1920
];

Map<String, dynamic> _data(String lang) => lang == 'hu'
    ? {
        'name': 'Kovács Anna',
        'quick': ['Gyógyszertár munka után', 'Visszahívni Pétert'],
        'notes': [
          'Kiadás 2.4',
          'Nézd át a ',
          'változásnaplót',
          ' és a ',
          'kiadási oldalt',
          'Képernyőképek frissítése',
          'Fordítások ellenőrzése',
        ],
        'projects': [
          ['work', 'Munka', 0xFF4F6BED, 'work'],
          ['home', 'Otthon', 0xFF22A06B, 'home'],
          ['trip', 'Nyári utazás', 0xFFF97316, 'travel'],
          ['fit', 'Edzés', 0xFFEF4444, 'fitness'],
        ],
        'lists': [
          ['sprint', 'work', 'Sprint 24'],
          ['meet', 'work', 'Megbeszélések'],
          ['shop', 'home', 'Bevásárlás'],
          ['reno', 'home', 'Felújítás'],
          ['pack', 'trip', 'Csomagolás'],
        ],
        'tasks': [
          [
            't1',
            'sprint',
            'Kiadási jegyzet véglegesítése',
            'critical',
            0,
            ['kiadás'],
            ['Changelog', 'Képernyőképek', 'Fordítások', 'Jóváhagyás'],
            2,
            18,
          ],
          [
            't2',
            'sprint',
            'Bejelentkezési hiba javítása',
            'high',
            0,
            ['bug'],
            [],
            0,
            20,
          ],
          [
            't3',
            'sprint',
            'Kódátnézés: szinkron modul',
            'medium',
            1,
            ['review'],
            ['Firestore réteg', 'Tesztek'],
            1,
            null,
          ],
          [
            't4',
            'sprint',
            'Dokumentáció frissítése',
            'low',
            3,
            [],
            [],
            0,
            null,
          ],
          [
            't5',
            'meet',
            'Heti egyeztetés a csapattal',
            'none',
            0,
            ['meeting'],
            [],
            0,
            19,
          ],
          ['t6', 'shop', 'Tej, kenyér, gyümölcs', 'none', 0, [], [], 0, null],
          [
            't7',
            'reno',
            'Festék kiválasztása a nappaliba',
            'medium',
            4,
            ['otthon'],
            ['Színminták', 'Árajánlat'],
            1,
            null,
          ],
          [
            't8',
            'pack',
            'Útlevél ellenőrzése',
            'critical',
            2,
            ['utazás'],
            [],
            0,
            null,
          ],
          [
            't9',
            'pack',
            'Szállás visszaigazolása',
            'high',
            5,
            ['utazás'],
            [],
            0,
            null,
          ],
        ],
        'done': [
          ['d1', 'sprint', 'Tervezési megbeszélés'],
          ['d2', 'sprint', 'Ikonok exportálása'],
          ['d3', 'shop', 'Kávé'],
        ],
      }
    : {
        'name': 'Anna Smith',
        'quick': ['Pharmacy after work', 'Call Peter back'],
        'notes': [
          'Release 2.4',
          'Check the ',
          'changelog',
          ' and the ',
          'release page',
          'Update screenshots',
          'Review translations',
        ],
        'projects': [
          ['work', 'Work', 0xFF4F6BED, 'work'],
          ['home', 'Home', 0xFF22A06B, 'home'],
          ['trip', 'Summer trip', 0xFFF97316, 'travel'],
          ['fit', 'Fitness', 0xFFEF4444, 'fitness'],
        ],
        'lists': [
          ['sprint', 'work', 'Sprint 24'],
          ['meet', 'work', 'Meetings'],
          ['shop', 'home', 'Groceries'],
          ['reno', 'home', 'Renovation'],
          ['pack', 'trip', 'Packing'],
        ],
        'tasks': [
          [
            't1',
            'sprint',
            'Finalize release notes',
            'critical',
            0,
            ['release'],
            ['Changelog', 'Screenshots', 'Translations', 'Sign-off'],
            2,
            18,
          ],
          [
            't2',
            'sprint',
            'Fix sign-in bug',
            'high',
            0,
            ['bug'],
            [],
            0,
            20,
          ],
          [
            't3',
            'sprint',
            'Code review: sync module',
            'medium',
            1,
            ['review'],
            ['Firestore layer', 'Tests'],
            1,
            null,
          ],
          ['t4', 'sprint', 'Update documentation', 'low', 3, [], [], 0, null],
          [
            't5',
            'meet',
            'Weekly team sync',
            'none',
            0,
            ['meeting'],
            [],
            0,
            19,
          ],
          ['t6', 'shop', 'Milk, bread, fruit', 'none', 0, [], [], 0, null],
          [
            't7',
            'reno',
            'Pick paint for the living room',
            'medium',
            4,
            ['home'],
            ['Color samples', 'Quote'],
            1,
            null,
          ],
          [
            't8',
            'pack',
            'Check passport',
            'critical',
            2,
            ['travel'],
            [],
            0,
            null,
          ],
          [
            't9',
            'pack',
            'Confirm accommodation',
            'high',
            5,
            ['travel'],
            [],
            0,
            null,
          ],
        ],
        'done': [
          ['d1', 'sprint', 'Planning meeting'],
          ['d2', 'sprint', 'Export icons'],
          ['d3', 'shop', 'Coffee'],
        ],
      };

/// Formázott jegyzet (Quill Delta) a kiemelt feladathoz.
String _notesDelta(List n) => jsonEncode([
  {'insert': n[0]},
  {
    'insert': '\n',
    'attributes': {'header': 3},
  },
  {'insert': n[1]},
  {
    'insert': n[2],
    'attributes': {'bold': true},
  },
  {'insert': n[3]},
  {
    'insert': n[4],
    'attributes': {'link': 'https://example.com'},
  },
  {'insert': '.\n'},
  {'insert': n[5]},
  {
    'insert': '\n',
    'attributes': {'list': 'bullet'},
  },
  {'insert': n[6]},
  {
    'insert': '\n',
    'attributes': {'list': 'bullet'},
  },
]);

Future<FakeFirebaseFirestore> _seed(String lang) async {
  final d = _data(lang);
  final db = FakeFirebaseFirestore();
  final root = db.collection('users').doc('u1');
  final base = DateTime.now();
  final today = DateTime(base.year, base.month, base.day);
  var i = 0;
  for (final p in d['projects'] as List) {
    await root.collection('projects').doc(p[0] as String).set({
      'name': p[1],
      'colorValue': p[2],
      'iconKey': p[3],
      'archived': false,
      'createdAt': today.add(Duration(minutes: i++)),
    });
  }
  final listProject = <String, String>{};
  for (final l in d['lists'] as List) {
    listProject[l[0] as String] = l[1] as String;
    await root.collection('lists').doc(l[0] as String).set({
      'projectId': l[1],
      'name': l[2],
      'createdAt': today.add(Duration(minutes: i++)),
    });
  }
  final tags = <String>{};
  for (final t in d['tasks'] as List) {
    final subtasks = t[6] as List;
    final doneSubs = t[7] as int;
    final hour = t[8] as int?;
    final day = today.add(Duration(days: t[4] as int));
    tags.addAll((t[5] as List).cast<String>());
    await root.collection('tasks').doc(t[0] as String).set({
      'projectId': listProject[t[1]],
      'listId': t[1],
      'title': t[2],
      'notes': t[0] == 't1' ? (d['notes'] as List).join(' ') : '',
      if (t[0] == 't1') 'notesDelta': _notesDelta(d['notes'] as List),
      'isDone': false,
      'priority': t[3],
      'dueDate': hour == null ? day : day.add(Duration(hours: hour)),
      'hasDueTime': hour != null,
      'tags': t[5],
      'subtasks': [
        for (var s = 0; s < subtasks.length; s++)
          {'id': 's$s', 'title': subtasks[s], 'isDone': s < doneSubs},
      ],
      'createdAt': today.add(Duration(minutes: i++)),
    });
  }
  for (final t in d['done'] as List) {
    await root.collection('tasks').doc(t[0] as String).set({
      'projectId': listProject[t[1]],
      'listId': t[1],
      'title': t[2],
      'isDone': true,
      'completedAt': DateTime.now(),
      'priority': 'none',
      'tags': <String>[],
      'subtasks': <Map<String, dynamic>>[],
      'createdAt': today,
    });
  }
  final quick = d['quick'] as List;
  for (var q = 0; q < quick.length; q++) {
    await root.collection('tasks').doc('q$q').set({
      'projectId': '',
      'listId': '',
      'title': quick[q],
      'isDone': false,
      'priority': q == 0 ? 'medium' : 'none',
      'tags': <String>[],
      'subtasks': <Map<String, dynamic>>[],
      'createdAt': today.add(Duration(minutes: i++)),
    });
  }
  for (final tag in tags) {
    await root.collection('tags').doc(tag).set({'name': tag});
  }
  return db;
}

void main() {
  setUpAll(() async {
    await _loadFonts();
    await initializeDateFormatting();
  });

  for (final lang in ['hu']) {
    for (final device in _devices) {
      testWidgets('$lang ${device.name}', (tester) async {
        debugDefaultTargetPlatformOverride = device.platform;
        debugDisableShadows = false;
        tester.platformDispatcher.localesTestValue = [Locale(lang)];
        tester.view.physicalSize = device.size * device.ratio;
        tester.view.devicePixelRatio = device.ratio;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearLocalesTestValue);

        final db = await _seed(lang);
        SharedPreferences.setMockInitialValues({
          if (device.name.endsWith('dark')) 'themeMode': 'dark',
        });
        final prefs = await SharedPreferences.getInstance();
        final user = AuthUser(
          uid: 'u1',
          email: 'anna@example.com',
          displayName: _data(lang)['name'] as String,
          emailVerified: true,
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authStateProvider.overrideWith((ref) => Stream.value(user)),
              sharedPreferencesProvider.overrideWithValue(prefs),
              pushEnabledProvider.overrideWithValue(false),
              authServiceProvider.overrideWithValue(_FakeAuth()),
              userStoreProvider.overrideWithValue(
                UserScopedStore(uid: 'u1', firestore: db),
              ),
            ],
            child: const TodoApp(),
          ),
        );
        await tester.pumpAndSettle();
        final router = ProviderScope.containerOf(
          tester.element(find.byType(TodoApp)),
        ).read(appRouterProvider);
        final dir = '../../build/design_preview/${device.name}';

        Future<void> shot(String name) async {
          await tester.pumpAndSettle();
          await expectLater(
            find.byType(TodoApp),
            matchesGoldenFile('$dir/$name.png'),
          );
        }

        // 1. Összesítő
        await shot('01_summary');

        // 2. Lista részfeladatokkal, címkékkel
        router.go(AppRoutes.list('work', 'sprint'));
        await shot('02_list');
        await tester.tap(find.byType(PopupMenuButton<String>).first);
        await shot('02b_folder_menu');
        await tester.tapAt(const Offset(5, 400));
        await tester.pumpAndSettle();

        // 3. Feladat szerkesztése
        await tester.tap(
          find.text(
            lang == 'hu'
                ? 'Kiadási jegyzet véglegesítése'
                : 'Finalize release notes',
          ),
        );
        await shot('03_task');
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();

        // 4. Projektek
        router.go(AppRoutes.projects);
        await shot('04_projects');

        // 5. Keresés címkére szűrve (a címkefelhőből)
        router.go(AppRoutes.search(tag: lang == 'hu' ? 'utazás' : 'travel'));
        await shot('05_search');

        router.go('/settings/notifications');
        await shot('06_settings');
        router.go(AppRoutes.recentlyDone);
        await shot('07_done');

        debugDefaultTargetPlatformOverride = null;
        debugDisableShadows = true;
      });
    }
  }
  testWidgets('auth', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    tester.platformDispatcher.localesTestValue = [const Locale('hu')];
    tester.view.physicalSize = const Size(390, 844) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(null)),
          sharedPreferencesProvider.overrideWithValue(prefs),
          pushEnabledProvider.overrideWithValue(false),
          authServiceProvider.overrideWithValue(_FakeAuth()),
        ],
        child: const TodoApp(),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(TodoApp),
      matchesGoldenFile('../../build/design_preview/phone/00_auth.png'),
    );
    debugDefaultTargetPlatformOverride = null;
  });
}

class _FakeAuth implements AuthService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
