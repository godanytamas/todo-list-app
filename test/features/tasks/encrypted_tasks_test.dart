import 'package:alpha_todo/core/crypto/folder_crypto.dart';
import 'package:alpha_todo/features/tasks/data/tasks_repository.dart';
import 'package:alpha_todo/features/tasks/domain/subtask.dart';
import 'package:alpha_todo/features/tasks/domain/todo_task.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_kit/firebase_kit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('titkosított mappában a cím, jegyzet, címkék nem olvashatók', () async {
    final db = FakeFirebaseFirestore();
    final store = UserScopedStore(uid: 'u1', firestore: db);
    final key = FolderCrypto.newKey();
    final repo = TasksRepository(
      store,
      keys: {'l1': key},
      encryptedLists: {'l1'},
    );
    final task = TodoTask(
      id: 't1',
      projectId: 'p1',
      listId: 'l1',
      title: 'Titkos tej',
      notes: 'jegyzet',
      tags: const ['bolt'],
      dueDate: DateTime(2026, 12, 1),
      subtasks: const [Subtask(id: 's', title: 'Részlet')],
    );
    await repo.save(task, isNew: true);

    final raw = (await db.doc('users/u1/tasks/t1').get()).data()!;
    expect(raw['title'], '');
    expect(raw['enc'], isA<Map<String, dynamic>>());
    for (final word in ['Titkos', 'jegyzet', 'bolt', 'Részlet']) {
      expect(raw.toString().contains(word), isFalse, reason: word);
    }
    expect(raw['dueDate'], isNotNull);

    // Kulccsal olvasható.
    final open = await repo.watchByList('l1').first;
    expect(open.single.title, 'Titkos tej');
    expect(open.single.tags, ['bolt']);
    expect(open.single.subtasks.single.title, 'Részlet');

    // Kulcs nélkül üres, és írni sem lehet.
    final locked = TasksRepository(store, encryptedLists: {'l1'});
    expect((await locked.watchByList('l1').first).single.title, isEmpty);
    expect(() => locked.save(task), throwsStateError);

    // Rossz kulccsal sem fejthető vissza.
    final wrong = TasksRepository(
      store,
      keys: {'l1': FolderCrypto.newKey()},
      encryptedLists: {'l1'},
    );
    expect((await wrong.watchByList('l1').first).single.title, isEmpty);
  });

  test('titkosítás nélküli mappába visszaírva ismét olvasható', () async {
    final db = FakeFirebaseFirestore();
    final store = UserScopedStore(uid: 'u1', firestore: db);
    final key = FolderCrypto.newKey();
    final enc = TasksRepository(
      store,
      keys: {'l1': key},
      encryptedLists: {'l1'},
    );
    const task = TodoTask(id: 't1', projectId: 'p1', listId: 'l1', title: 'A');
    await enc.save(task, isNew: true);
    final tasks = await enc.watchByList('l1').first;

    await TasksRepository(store).rewriteList('l1', tasks);
    final raw = (await db.doc('users/u1/tasks/t1').get()).data()!;
    expect(raw['title'], 'A');
    expect(raw['enc'], isNull);
  });
}
