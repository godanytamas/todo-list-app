import 'package:alpha_todo/core/providers/firebase_providers.dart';
import 'package:alpha_todo/core/settings/app_preferences.dart';
import 'package:alpha_todo/features/sync/application/sync_conflicts.dart';
import 'package:alpha_todo/features/tasks/application/tasks_providers.dart';
import 'package:alpha_todo/features/tasks/data/task_sync.dart';
import 'package:alpha_todo/features/tasks/data/tasks_repository.dart';
import 'package:alpha_todo/features/tasks/domain/todo_task.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_kit/firebase_kit.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Két felhasználó egy megosztott projekt feladatán: A (ez az eszköz) és B
/// (egy másik eszköz, pl. offline szerkesztés után).
TasksRepository _repo(
  FakeFirebaseFirestore db,
  String uid, {
  SyncWriter? sync,
}) => TasksRepository(
  UserScopedStore(uid: uid, firestore: db),
  members: (_) => ['u1', 'u2'],
  sync: sync ?? SyncWriter(writer: 'dev-$uid', uid: uid),
);

Future<TodoTask> _seed(TasksRepository repo) async {
  final task = TodoTask(id: 't1', projectId: 'p1', title: 'Tej');
  await repo.save(task, isNew: true);
  return (await repo.get('t1'))!;
}

void main() {
  test(
    'a mentés csak a megváltozott részeket írja (nincs felülírás)',
    () async {
      final db = FakeFirebaseFirestore();
      final a = _repo(db, 'u1');
      final b = _repo(db, 'u2');
      final base = await _seed(a);

      // Mindketten ugyanabból az állapotból szerkesztenek, más-más részt.
      await a.save(base.copyWith(title: 'Kakaó'), previous: base);
      await b.save(
        base.copyWith(dueDate: () => DateTime(2026, 12, 24)),
        previous: base,
      );

      final t = (await a.get('t1'))!;
      expect(t.title, 'Kakaó');
      expect(t.dueDate, DateTime(2026, 12, 24));
    },
  );

  test('mentés előtt: ugyanazt a részt más is módosította', () async {
    final db = FakeFirebaseFirestore();
    final a = _repo(db, 'u1');
    final b = _repo(db, 'u2');
    final base = await _seed(a);
    await a.save(base.copyWith(title: 'Kakaó'), previous: base);

    // B a régi állapotból szerkeszt.
    final (clash, current) = await b.conflictsBeforeSave(
      base.copyWith(title: 'Kifli'),
      base,
    );
    expect(clash, {TaskSync.title});
    expect(current?.title, 'Kakaó');

    // Más részt módosítva nincs ütközés.
    final (none, _) = await b.conflictsBeforeSave(
      base.copyWith(isUrgent: true),
      base,
    );
    expect(none, isEmpty);

    // A saját korábbi mentésem nem ütközés.
    final (own, _) = await a.conflictsBeforeSave(
      base.copyWith(title: 'Kávé'),
      base,
    );
    expect(own, isEmpty);
  });

  test('utólag felismert ütközés és a saját változat visszaállítása', () async {
    SharedPreferences.setMockInitialValues({'syncDeviceId': 'dev-u1'});
    final prefs = await SharedPreferences.getInstance();
    final db = FakeFirebaseFirestore();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        currentUidProvider.overrideWithValue('u1'),
        userStoreProvider.overrideWithValue(
          UserScopedStore(uid: 'u1', firestore: db),
        ),
        tasksRepositoryProvider.overrideWith(
          (ref) => _repo(db, 'u1', sync: ref.watch(syncWriterProvider)),
        ),
      ],
    );
    addTearDown(container.dispose);
    final a = container.read(tasksRepositoryProvider);
    final b = _repo(db, 'u2');
    expect(container.read(syncConflictsProvider), isEmpty);

    final base = await _seed(a);
    // A online átnevezi.
    await a.save(base.copyWith(title: 'Kakaó'), previous: base);
    await pumpEventQueue();
    expect(container.read(syncConflictsProvider), isEmpty);

    // B offline, a régi állapotból nevezte át; később ért fel.
    await b.save(base.copyWith(title: 'Kifli'), previous: base);
    await pumpEventQueue();

    final conflicts = container.read(syncConflictsProvider);
    expect(conflicts, hasLength(1));
    final c = conflicts.single;
    expect(c.group, TaskSync.title);
    expect(FieldSync.decode(c.mine), 'Kakaó');
    expect(FieldSync.decode(c.theirs), 'Kifli');
    expect(c.byUid, 'u2');

    // A visszaállítja a sajátját.
    await container
        .read(syncConflictsProvider.notifier)
        .resolve(c, keepMine: true);
    await pumpEventQueue();
    expect((await a.get('t1'))!.title, 'Kakaó');
    expect(container.read(syncConflictsProvider), isEmpty);
  });

  test('ha más a mi változásunkra építve ír, az nem ütközés', () async {
    SharedPreferences.setMockInitialValues({'syncDeviceId': 'dev-u1'});
    final prefs = await SharedPreferences.getInstance();
    final db = FakeFirebaseFirestore();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        currentUidProvider.overrideWithValue('u1'),
        userStoreProvider.overrideWithValue(
          UserScopedStore(uid: 'u1', firestore: db),
        ),
      ],
    );
    addTearDown(container.dispose);
    final a = _repo(db, 'u1', sync: container.read(syncWriterProvider));
    final b = _repo(db, 'u2');
    container.read(syncConflictsProvider);

    final base = await _seed(a);
    final mine = base.copyWith(title: 'Kakaó');
    await a.save(mine, previous: base);
    await pumpEventQueue();
    // B már látta A változását.
    await b.save(mine.copyWith(title: 'Kakaó és tej'), previous: mine);
    await pumpEventQueue();
    expect(container.read(syncConflictsProvider), isEmpty);
  });
}
