import 'package:alpha_todo/features/releases/data/releases_repository.dart';
import 'package:alpha_todo/features/releases/domain/release.dart';
import 'package:alpha_todo/features/releases/domain/roadmap_layout.dart';
import 'package:alpha_todo/features/subscription/domain/tier.dart';
import 'package:alpha_todo/features/tasks/data/task_sync.dart';
import 'package:alpha_todo/features/tasks/data/tasks_repository.dart';
import 'package:alpha_todo/features/tasks/domain/todo_task.dart';
import 'package:alpha_todo/features/timetracking/domain/time_entry.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_kit/firebase_kit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Release', () {
    test('lejárt: a céldátum elmúlt, de nincs kiadva', () {
      final now = DateTime(2027, 3, 10, 12);
      final r = Release(
        id: 'r',
        projectId: 'p',
        name: 'v1',
        targetDate: DateTime(2027, 3, 9),
      );
      expect(r.isOverdue(now), isTrue);
      // A céldátum napján még nem lejárt.
      expect(
        r.copyWith(targetDate: () => DateTime(2027, 3, 10)).isOverdue(now),
        isFalse,
      );
      expect(
        r.copyWith(status: ReleaseStatus.released).isOverdue(now),
        isFalse,
      );
      expect(r.copyWith(targetDate: () => null).isOverdue(now), isFalse);
    });

    test('rendezés: céldátum szerint, dátum nélküliek a végén', () {
      Release r(String n, DateTime? d) =>
          Release(id: n, projectId: 'p', name: n, targetDate: d);
      final list = [
        r('c', null),
        r('b', DateTime(2027, 5)),
        r('a', DateTime(2027, 2)),
        r('d', DateTime(2027, 2)),
      ]..sort(Release.compare);
      expect([for (final x in list) x.name], ['a', 'd', 'b', 'c']);
    });

    test('haladás: kész / összes és a logolt idő', () {
      TodoTask t(
        String id, {
        String? release,
        bool done = false,
        int min = 0,
      }) => TodoTask(
        id: id,
        projectId: 'p',
        title: id,
        releaseId: release,
        isDone: done,
        timeEntries: [
          if (min > 0)
            TimeEntry(id: 'e$id', uid: 'u', minutes: min, day: DateTime(2027)),
        ],
      );
      final p = ReleaseProgress.of('r1', [
        t('a', release: 'r1', done: true, min: 30),
        t('b', release: 'r1', min: 15),
        t('c', release: 'r1'),
        t('d', release: 'r2', done: true, min: 99),
        t('e'),
      ]);
      expect(p.done, 1);
      expect(p.total, 3);
      expect(p.minutes, 45);
      expect(p.ratio, closeTo(1 / 3, 1e-9));
      expect(ReleaseProgress.empty.ratio, 0);
    });

    test('csak a fizetős csomagban', () {
      expect(TierLimits.free.releases, isFalse);
      expect(TierLimits.pro.releases, isTrue);
      expect(TierLimits.team.releases, isTrue);
    });
  });

  group('Roadmap', () {
    test('idővonal: a dátumokat és a mai napot fogja át', () {
      final t = RoadmapTimeline.covering(
        [DateTime(2027, 5, 20), DateTime(2027, 1, 3)],
        scale: RoadmapScale.month,
        now: DateTime(2027, 3, 1),
      );
      expect(t.periods.first, DateTime(2026, 12));
      expect(t.periods.last, DateTime(2027, 6));
      expect(t.position(DateTime(2026, 12, 1)), 0);
      expect(t.position(DateTime(2027, 1, 1)), 1);
      // Hónap közepe kb. fél időszak.
      expect(t.position(DateTime(2027, 4, 16)), closeTo(4.5, 0.01));
    });

    test('negyedéves skála', () {
      final t = RoadmapTimeline.covering(
        [DateTime(2027, 8, 15)],
        scale: RoadmapScale.quarter,
        now: DateTime(2027, 2, 1),
      );
      expect(
        RoadmapTimeline.periodStart(DateTime(2027, 8, 15), t.scale),
        DateTime(2027, 7),
      );
      expect(t.periods.first, DateTime(2026, 10));
      expect(t.periods.length, greaterThanOrEqualTo(6));
      expect(t.position(DateTime(2027, 4, 1)), 2);
    });

    test('a címkék nem fedik egymást: ütközéskor új sor', () {
      Release r(String id, DateTime d, {DateTime? start}) => Release(
        id: id,
        projectId: 'p',
        name: id,
        targetDate: d,
        startDate: start,
      );
      double x(DateTime d) => d.difference(DateTime(2027)).inDays * 4.0;
      final items = layoutRoadmapRows(
        [
          r('a', DateTime(2027, 1, 10)),
          r('b', DateTime(2027, 1, 20)),
          r('c', DateTime(2027, 6, 1)),
          r('d', DateTime(2027, 3, 1), start: DateTime(2027, 1, 5)),
          Release(id: 'x', projectId: 'p', name: 'x'),
        ],
        x: x,
        labelWidth: 150,
      );
      final row = {for (final i in items) i.release.id: i.row};
      expect(row.containsKey('x'), isFalse);
      // A „d” sáv kezdődik a legkorábban, így az első sorba kerül.
      expect(row['d'], 0);
      expect(row['a'], isNot(row['d']));
      expect(row['b'], isNot(row['a']));
      // Messze utánuk: újra az első sor.
      expect(row['c'], 0);
    });
  });

  group('Repository', () {
    test('release mentése, állapot, feladat áthelyezése', () async {
      final db = FakeFirebaseFirestore();
      final store = UserScopedStore(uid: 'u1', firestore: db);
      final repo = ReleasesRepository(store, members: (_) => ['u1', 'u2']);
      final r = Release(
        id: repo.newId(),
        projectId: 'p1',
        name: 'v1.0',
        targetDate: DateTime(2027, 4, 1),
      );
      await repo.create(r);
      var raw = (await db.doc('releases/${r.id}').get()).data()!;
      expect(raw['access'], ['u1', 'u2']);
      expect(raw['status'], 'planned');
      expect(raw['createdBy'], 'u1');

      final saved = (await repo.watchOne(r.id).first)!;
      expect(saved.name, 'v1.0');
      expect(saved.targetDate, DateTime(2027, 4, 1));
      await repo.save(
        saved.copyWith(name: 'v1.1', colorValue: () => 0xFF2E9BF0),
        previous: saved,
      );
      await repo.setStatus(saved, ReleaseStatus.released);
      raw = (await db.doc('releases/${r.id}').get()).data()!;
      expect(raw['name'], 'v1.1');
      expect(raw['colorValue'], 0xFF2E9BF0);
      expect(raw['status'], 'released');
      expect(raw['releasedAt'], isNotNull);
      expect((await repo.watchByProject('p1').first).single.isReleased, isTrue);

      final tasks = TasksRepository(store, members: (_) => ['u1', 'u2']);
      final task = TodoTask(id: 't1', projectId: 'p1', title: 'Feladat');
      await tasks.save(task, isNew: true);
      await tasks.setRelease(task, r.id);
      expect((await tasks.get('t1'))!.releaseId, r.id);
      // Gyors listás feladatnak nincs release-e.
      const quick = TodoTask(id: 't2', projectId: '', title: 'Gyors');
      await tasks.save(quick, isNew: true);
      await tasks.setRelease(quick, r.id);
      expect((await tasks.get('t2'))!.releaseId, isNull);

      await repo.delete(r.id);
      expect(await repo.watchOne(r.id).first, isNull);
    });

    test('a release külön ütközési csoport', () {
      const t = TodoTask(id: 't', projectId: 'p', title: 'x');
      final a = TaskSync.groups(t);
      final b = TaskSync.groups(t.copyWith(releaseId: () => 'r1'));
      expect(FieldSync.changed(a, b), {TaskSync.release});
      expect(TaskSync.apply(t, TaskSync.release, 'r9').releaseId, 'r9');
    });
  });
}
