import 'package:alpha_todo/features/tasks/data/tasks_repository.dart';
import 'package:alpha_todo/features/tasks/domain/recurrence.dart';
import 'package:alpha_todo/features/tasks/domain/subtask.dart';
import 'package:alpha_todo/features/tasks/domain/todo_task.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_kit/firebase_kit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Recurrence.nextAfter', () {
    test('naponta és N naponta, az időpont marad', () {
      final from = DateTime(2026, 11, 27, 9, 30);
      expect(
        const Recurrence(unit: RecurrenceUnit.day).nextAfter(from),
        DateTime(2026, 11, 28, 9, 30),
      );
      expect(
        const Recurrence(unit: RecurrenceUnit.day, interval: 3).nextAfter(from),
        DateTime(2026, 11, 30, 9, 30),
      );
    });

    test('minden második csütörtökön', () {
      const r = Recurrence(
        unit: RecurrenceUnit.week,
        interval: 2,
        weekdays: {DateTime.thursday},
      );
      // 2026.11.26 csütörtök → két héttel később.
      expect(r.nextAfter(DateTime(2026, 11, 26)), DateTime(2026, 12, 10));
    });

    test('hetente több napon', () {
      const r = Recurrence(
        unit: RecurrenceUnit.week,
        weekdays: {DateTime.monday, DateTime.friday},
      );
      // Péntek után hétfő, hétfő után péntek.
      expect(r.nextAfter(DateTime(2026, 11, 27)), DateTime(2026, 11, 30));
      expect(r.nextAfter(DateTime(2026, 11, 30)), DateTime(2026, 12, 4));
    });

    test('havonta: a hónap utolsó napjára igazít', () {
      const r = Recurrence(unit: RecurrenceUnit.month);
      expect(r.nextAfter(DateTime(2026, 1, 31)), DateTime(2026, 2, 28));
      expect(r.nextAfter(DateTime(2026, 11, 15)), DateTime(2026, 12, 15));
    });

    test('évente', () {
      const r = Recurrence(unit: RecurrenceUnit.year);
      expect(r.nextAfter(DateTime(2028, 2, 29)), DateTime(2029, 2, 28));
    });
  });

  test('nextDue: lejárt napi feladat holnapra ugrik', () {
    const r = Recurrence(unit: RecurrenceUnit.day);
    final now = DateTime(2026, 11, 27, 15);
    expect(r.nextDue(DateTime(2026, 11, 20), now), DateTime(2026, 11, 28));
    expect(r.nextDue(DateTime(2026, 11, 27), now), DateTime(2026, 11, 28));
    // Korán teljesítve: a határidő utáni alkalom.
    expect(r.nextDue(DateTime(2026, 11, 30), now), DateTime(2026, 12, 1));
  });

  test('map oda-vissza', () {
    const r = Recurrence(
      unit: RecurrenceUnit.week,
      interval: 2,
      weekdays: {4, 1},
    );
    expect(Recurrence.fromMap(r.toMap()), r);
    expect(Recurrence.fromMap(null), isNull);
    expect(Recurrence.fromMap({'unit': 'x'}), isNull);
  });

  test('teljesítéskor létrejön a következő, visszavonáskor törlődik', () async {
    final db = FakeFirebaseFirestore();
    final repo = TasksRepository(UserScopedStore(uid: 'u1', firestore: db));
    const rule = Recurrence(unit: RecurrenceUnit.day);
    final task = TodoTask(
      id: 't1',
      projectId: '',
      listId: '',
      title: 'Vitamin',
      dueDate: DateTime(2026, 11, 27),
      isUrgent: true,
      recurrence: rule,
      subtasks: const [Subtask(id: 's', title: 'A', isDone: true)],
    );
    await repo.save(task, isNew: true);

    await repo.setDone(task, true, now: DateTime(2026, 11, 27, 10));
    final col = db.collection('users/u1/tasks');
    var all = await col.get();
    expect(all.docs, hasLength(2));
    final done = (await col.doc('t1').get()).data()!;
    expect(done['isDone'], isTrue);
    final nextId = done['nextId'] as String;
    final next = (await col.doc(nextId).get()).data()!;
    expect(next['isDone'], isFalse);
    expect(next['isUrgent'], isTrue);
    expect(next['recurrence'], rule.toMap());
    expect((next['subtasks'] as List).single['isDone'], isFalse);
    expect((next['dueDate'] as dynamic).toDate(), DateTime(2026, 11, 28));

    // Visszavonás: a következő alkalom törlődik.
    final doneTask = task.copyWith(isDone: true, nextId: () => nextId);
    await repo.setDone(doneTask, false);
    all = await col.get();
    expect(all.docs.map((d) => d.id), ['t1']);
    expect((await col.doc('t1').get()).data()!['nextId'], isNull);
  });
}
