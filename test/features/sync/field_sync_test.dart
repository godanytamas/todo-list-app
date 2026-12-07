import 'dart:async';

import 'package:alpha_todo/features/sync/domain/sync_journal.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_kit/firebase_kit.dart';
import 'package:flutter_test/flutter_test.dart';

SyncJournalEntry _entry(Object? value, {bool seen = true}) => SyncJournalEntry(
  collection: 'tasks',
  docId: 't1',
  group: 'title',
  value: FieldSync.encode(value),
  at: DateTime(2026, 12, 5),
  seen: seen,
);

FieldStamp _stamp({
  required Object? base,
  required Object? next,
  String writer = 'B',
  bool merge = false,
}) => FieldStamp(
  base: FieldSync.hash(base),
  hash: FieldSync.hash(next),
  writer: writer,
  uid: 'u-$writer',
  merge: merge,
);

void main() {
  group('FieldSync', () {
    test('a kulcsok sorrendje és a szám típusa nem számít', () {
      expect(FieldSync.same({'a': 1, 'b': 2.0}, {'b': 2, 'a': 1.0}), isTrue);
      expect(FieldSync.same({'a': 1}, {'a': 2}), isFalse);
    });

    test('időbélyeg és dátum ugyanaz, és visszafejthető', () {
      final d = DateTime.utc(2026, 12, 5, 10, 30);
      final ts = Timestamp.fromDate(d);
      expect(FieldSync.same(d, ts), isTrue);
      final back = FieldSync.decode(FieldSync.encode({'due': ts}));
      expect(back, {'due': ts});
    });

    test('bélyeg csak a megváltozott csoportokra', () {
      final writer = SyncWriter(writer: 'A', uid: 'u1');
      final stamps = writer.stamp(
        'tasks',
        't1',
        base: {
          'title': 'Régi',
          'tags': ['x'],
        },
        next: {
          'title': 'Új',
          'tags': ['x'],
        },
      );
      expect(stamps.keys, ['sync.title']);
      final s = FieldStamp.from(stamps['sync.title'])!;
      expect(s.base, FieldSync.hash('Régi'));
      expect(s.hash, FieldSync.hash('Új'));
      expect(s.writer, 'A');
    });
  });

  group('evaluateEntry', () {
    SyncVerdict eval(Object? mine, Object? current, FieldStamp? stamp) =>
        evaluateEntry(
          _entry(mine),
          exists: true,
          current: current,
          stamp: stamp,
          writer: 'A',
        );

    test('még a mi írásunk az utolsó: várunk', () {
      expect(
        eval('X', 'X', _stamp(base: 'T', next: 'X', writer: 'A')),
        SyncVerdict.pending,
      );
    });

    test('más a mi értékünkre építve írt: rendben', () {
      expect(eval('X', 'Y', _stamp(base: 'X', next: 'Y')), SyncVerdict.settled);
    });

    test('más a régi állapotból írt felül (offline): ütközés', () {
      expect(
        eval('X', 'Y', _stamp(base: 'T', next: 'Y')),
        SyncVerdict.conflict,
      );
    });

    test('ugyanarra az értékre állította: rendben', () {
      expect(eval('X', 'X', _stamp(base: 'T', next: 'X')), SyncVerdict.settled);
    });

    test('összefésült (közös szerkesztés) írás: rendben', () {
      expect(
        eval('X', 'XY', _stamp(base: null, next: 'XY', merge: true)),
        SyncVerdict.settled,
      );
    });

    test('amíg az írásunk nem látszott, a korábbi állapot nem számít', () {
      expect(
        evaluateEntry(
          _entry('X', seen: false),
          exists: true,
          current: 'Y',
          stamp: _stamp(base: 'T', next: 'Y'),
          writer: 'A',
        ),
        SyncVerdict.pending,
      );
    });

    test('törölt dokumentum: rendben', () {
      expect(
        evaluateEntry(
          _entry('X'),
          exists: false,
          current: null,
          stamp: null,
          writer: 'A',
        ),
        SyncVerdict.settled,
      );
    });
  });

  test('a dokumentum függő írása a visszaigazolással kiürül', () async {
    final write = Completer<void>();
    final done = SyncErrors.watch(write.future, path: 'notes/n1');
    await pumpEventQueue();
    expect(SyncErrors.pendingPaths.value, contains('notes/n1'));
    write.complete();
    await done;
    await pumpEventQueue();
    expect(SyncErrors.pendingPaths.value, isNot(contains('notes/n1')));
  });
}
