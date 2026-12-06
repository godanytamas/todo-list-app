import 'package:alpha_todo/features/tasks/data/tasks_repository.dart';
import 'package:alpha_todo/features/tasks/domain/todo_task.dart';
import 'package:alpha_todo/features/timetracking/data/time_entries_repository.dart';
import 'package:alpha_todo/features/timetracking/domain/time_entry.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_kit/firebase_kit.dart';
import 'package:flutter_test/flutter_test.dart';

TaskTimeEntry _e(
  String uid,
  int minutes,
  DateTime day, {
  String task = 't1',
  String project = 'p1',
  int createdAt = 0,
}) => (
  entry: TimeEntry(
    id: '$uid-$minutes-$day',
    uid: uid,
    minutes: minutes,
    day: day,
    createdAt: createdAt,
  ),
  taskId: task,
  taskTitle: 'Feladat $task',
  projectId: project,
);

void main() {
  group('TimeDurations.parse', () {
    final cases = {
      '1:30': 90,
      '0:45': 45,
      '1,5': 90,
      '1.25': 75,
      '2': 120,
      '90p': 90,
      '90 perc': 90,
      '45m': 45,
      '45 min': 45,
      '2ó': 120,
      '2 óra': 120,
      '1ó 30p': 90,
      '1 ó 30 p': 90,
      '1h30m': 90,
      '1h 15m': 75,
      '3 hours': 180,
      ' 30 P ': 30,
    };
    cases.forEach((input, minutes) {
      test('"$input" → $minutes perc', () {
        expect(TimeDurations.parse(input), minutes);
      });
    });

    for (final bad in ['', 'abc', '0', '0:00', '25h', '1:75', '1x', '-1']) {
      test(
        '"$bad" érvénytelen',
        () => expect(TimeDurations.parse(bad), isNull),
      );
    }
  });

  test('bejegyzés oda-vissza alakítása', () {
    final e = TimeEntry(
      id: 'a',
      uid: 'u1',
      minutes: 75,
      day: DateTime(2026, 3, 9),
      note: 'Tervezés',
      createdAt: 42,
    );
    final back = TimeEntry.fromMap(e.toMap())!;
    expect(back.toMap(), e.toMap());
    expect(e.toMap()['day'], '2026-03-09');
    expect(
      TimeEntry.listFrom([
        e.toMap(),
        'rossz',
        {'id': 1},
      ]),
      hasLength(1),
    );
  });

  group('MonthlyTimeReport', () {
    final all = [
      _e('me', 60, DateTime(2026, 12, 1), createdAt: 1),
      _e('me', 30, DateTime(2026, 12, 1), task: 't2', createdAt: 2),
      _e('other', 120, DateTime(2026, 12, 3), project: 'p2', task: 't3'),
      _e('me', 45, DateTime(2026, 12, 31), project: '', task: 't4'),
      _e('me', 999, DateTime(2026, 11, 30)),
      _e('me', 999, DateTime(2027, 1, 1)),
    ];

    test('csak a hónap saját bejegyzései', () {
      final r = MonthlyTimeReport.build(all, DateTime(2026, 12, 15), uid: 'me');
      expect(r.totalMinutes, 135);
      expect(r.entries.first.entry.day, DateTime(2026, 12, 31));
      expect(r.activeDays, 2);
      expect(r.byDay, hasLength(31));
      expect(r.byDay[0], 90);
      expect(r.byDay[30], 45);
      expect(r.byProject.map((e) => e.key).toList(), ['p1', '']);
      expect(r.byProject.first.value, 90);
      expect(r.byTask.first.key, 't1');
    });

    test('mindenki: a többi tag ideje is, személyenként', () {
      final r = MonthlyTimeReport.build(all, DateTime(2026, 12));
      expect(r.totalMinutes, 255);
      expect(r.byUser.first.key, 'me');
      expect(r.byUser.first.value, 135);
      expect(r.byUser.last.value, 120);
      expect(r.byProject.first.key, 'p2');
    });

    test('üres hónap', () {
      final r = MonthlyTimeReport.build(all, DateTime(2026, 2), uid: 'me');
      expect(r.isEmpty, isTrue);
      expect(r.byDay, hasLength(28));
    });
  });

  test(
    'rögzítés és törlés a feladat dokumentumában, mentés nem írja felül',
    () async {
      final db = FakeFirebaseFirestore();
      final store = UserScopedStore(uid: 'u1', firestore: db);
      final tasks = TasksRepository(store);
      final time = TimeEntriesRepository(store);
      final id = tasks.newId();
      final task = TodoTask(id: id, projectId: '', title: 'Munka');
      await tasks.save(task, isNew: true);

      final a = await time.add(id, minutes: 90, day: DateTime(2026, 12, 5, 15));
      await time.add(
        id,
        minutes: 30,
        day: DateTime(2026, 12, 4),
        note: ' kód ',
        now: DateTime(2026, 12, 5, 16),
      );
      var saved = (await tasks.get(id))!;
      expect(saved.timeEntries, hasLength(2));
      expect(saved.totalMinutes, 120);
      expect(saved.timeEntries.map((e) => e.note), contains('kód'));
      expect(saved.timeEntries.first.day, DateTime(2026, 12, 5));

      // A feladat mentése (régi példánnyal) nem törli a bejegyzéseket.
      await tasks.save(task.copyWith(title: 'Átnevezve'));
      saved = (await tasks.get(id))!;
      expect(saved.title, 'Átnevezve');
      expect(saved.timeEntries, hasLength(2));

      await time.remove(id, a);
      saved = (await tasks.get(id))!;
      expect(saved.timeEntries.map((e) => e.minutes), [30]);
    },
  );
}
