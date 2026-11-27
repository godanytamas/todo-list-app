import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_kit/firebase_kit.dart';
import 'package:flutter_test/flutter_test.dart';

class _Note {
  const _Note(this.id, this.text);
  final String id;
  final String text;
}

void main() {
  late FakeFirebaseFirestore db;
  late TypedCollection<_Note> notes;

  setUp(() {
    db = FakeFirebaseFirestore();
    notes = UserScopedStore(uid: 'u1', firestore: db).collection<_Note>(
      'notes',
      fromFirestore: (id, d) => _Note(id, d['text'] as String),
      toFirestore: (n) => {'text': n.text},
    );
  });

  test('a kollekció a felhasználó saját ágában van', () {
    expect(notes.path, 'users/u1/notes');
  });

  test('CRUD és valós idejű folyam', () async {
    final id = await notes.add(const _Note('', 'első'));
    expect((await notes.get(id))?.text, 'első');

    await notes.update(id, {'text': 'módosított'});
    final all = await notes.watchAll().first;
    expect(all.single.text, 'módosított');

    await notes.delete(id);
    expect(await notes.get(id), isNull);
  });

  test('deleteWhere több dokumentumot töröl', () async {
    for (var i = 0; i < 5; i++) {
      await notes.set('n$i', _Note('n$i', i.isEven ? 'páros' : 'páratlan'));
    }
    await notes.deleteWhere((q) => q.where('text', isEqualTo: 'páros'));
    final rest = await notes.getAll();
    expect(rest.map((n) => n.text), everyElement('páratlan'));
    expect(rest, hasLength(2));
  });

  test('konverterek', () {
    final d = DateTime(2026, 11, 27);
    expect(
      FirestoreConverters.toDateTime(FirestoreConverters.fromDateTime(d)),
      d,
    );
    expect(FirestoreConverters.toStringList(['a', 1, 'b']), ['a', 'b']);
    expect(FirestoreConverters.toDateTime(null), isNull);
  });
}
