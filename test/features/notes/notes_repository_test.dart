import 'package:alpha_todo/core/crypto/note_crypto.dart';
import 'package:alpha_todo/features/notes/data/notes_repository.dart';
import 'package:alpha_todo/features/notes/domain/note_lock.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_kit/firebase_kit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() => NoteCrypto.iterations = 1000);

  test('zárolt jegyzet tartalma titkosítva, kulccsal olvasható', () async {
    final db = FakeFirebaseFirestore();
    final repo = NotesRepository(UserScopedStore(uid: 'u1', firestore: db));
    final id = repo.create(projectId: 'p1', title: 'Titok');
    await pumpEventQueue();
    var note = (await repo.watch(id).first)!;
    const content = '[{"insert":"PIN: 1234\\n"}]';
    await repo.saveContent(note, content: content, plain: 'PIN: 1234');
    note = (await repo.watch(id).first)!;
    expect(note.preview, 'PIN: 1234');

    final key = NoteCrypto.newKey();
    final lock = await NoteLock.wrap('jelszo', key);
    await repo.setLock(note, lock, content: content, plain: '', key: key);
    final raw = (await db.doc('users/u1/notes/$id').get()).data()!;
    expect(raw['content'], isNull);
    expect(raw['preview'], '');
    expect('$raw', isNot(contains('1234')));

    note = (await repo.watch(id).first)!;
    expect(note.isLocked, isTrue);
    expect(await note.lock!.unwrap('rossz'), isNull);
    final unwrapped = await note.lock!.unwrap('jelszo');
    expect(NotesRepository.open(note, unwrapped!), content);

    // Zár kikapcsolása: ismét nyílt szöveg.
    await repo.setLock(note, null, content: content, plain: 'PIN: 1234');
    note = (await repo.watch(id).first)!;
    expect(note.isLocked, isFalse);
    expect(note.content, content);
  });
}
