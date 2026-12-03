import 'dart:math';

import 'package:alpha_todo/features/notes/data/live/note_ot_client.dart';
import 'package:flutter_quill/quill_delta.dart';
import 'package:flutter_test/flutter_test.dart';

/// Az RTDB napló helyettesítője: sorszámozott bejegyzések, írás csak a
/// következő szabad sorszámra.
class _Server {
  final log = <({String id, Delta op})>[];

  bool tryWrite(int rev, PendingOp op) {
    if (rev != log.length + 1) return false;
    log.add((id: op.id, op: op.delta));
    return true;
  }
}

class _Peer {
  _Peer(this.name, Delta initial)
    : client = NoteOtClient(revision: 0, document: initial),
      doc = initial;

  final String name;
  final NoteOtClient client;
  Delta doc;

  /// Ennyi bejegyzést dolgozott fel a szerver naplójából.
  int get seen => client.revision;

  void edit(Delta change) {
    doc = doc.compose(change);
    client.applyLocal(change);
  }

  void trySend(_Server server) {
    final op = client.takeForSend(name);
    if (op == null) return;
    if (!server.tryWrite(client.revision + 1, op)) client.sendFailed();
  }

  void receive(_Server server) {
    final next = server.log[client.revision];
    final remote = client.applyServer(client.revision + 1, next.id, next.op);
    if (remote != null && remote.isNotEmpty) doc = doc.compose(remote);
  }
}

String _text(Delta d) =>
    d.toList().map((op) => op.data is String ? op.data as String : '').join();

void main() {
  test(
    'két egyidejű beszúrás: mindkettő megmarad, mindenki ugyanazt látja',
    () {
      final initial = Delta()..insert('Hello\n');
      final server = _Server();
      final a = _Peer('a', initial);
      final b = _Peer('b', initial);

      a.edit(
        Delta()
          ..retain(5)
          ..insert(' Anna'),
      );
      b.edit(Delta()..insert('Béla: '));
      a.trySend(server);
      b.trySend(server); // elbukik: a már írt az 1. sorszámra
      a.receive(server);
      b.receive(server);
      b.trySend(server); // transzformálva, a 2. sorszámra
      a.receive(server);
      b.receive(server);

      expect(_text(a.doc), 'Béla: Hello Anna\n');
      expect(a.doc, b.doc);
      expect(a.client.hasPending, isFalse);
      expect(b.client.hasPending, isFalse);
    },
  );

  test('formázás és törlés egyszerre', () {
    final initial = Delta()..insert('abcdef\n');
    final server = _Server();
    final a = _Peer('a', initial);
    final b = _Peer('b', initial);

    a.edit(
      Delta()
        ..retain(1)
        ..retain(4, {'bold': true}),
    );
    b.edit(
      Delta()
        ..retain(2)
        ..delete(2),
    );
    b.trySend(server);
    a.trySend(server);
    for (final p in [a, b]) {
      while (p.seen < server.log.length) {
        p.receive(server);
      }
    }
    a.trySend(server);
    for (final p in [a, b]) {
      while (p.seen < server.log.length) {
        p.receive(server);
      }
    }
    expect(a.doc, b.doc);
    expect(_text(a.doc), 'abef\n');
    expect(
      a.doc,
      Delta()
        ..insert('a')
        ..insert('b', {'bold': true})
        ..insert('e', {'bold': true})
        ..insert('f\n'),
    );
  });

  test('véletlen egyidejű szerkesztések: mindig ugyanarra jutnak', () {
    for (var seed = 0; seed < 200; seed++) {
      final rnd = Random(seed);
      final initial = Delta()..insert('Közös jegyzet\n');
      final server = _Server();
      final peers = [for (var i = 0; i < 3; i++) _Peer('p$i', initial)];
      final inserted = <String>[];

      for (var step = 0; step < 120; step++) {
        final p = peers[rnd.nextInt(peers.length)];
        switch (rnd.nextInt(4)) {
          case 0:
          case 1:
            final len = p.doc.length - 1; // a záró sortörés marad
            final at = rnd.nextInt(len + 1);
            final word = '${p.name}$step;';
            inserted.add(word);
            final change = Delta();
            if (at > 0) change.retain(at);
            change.insert(word, rnd.nextBool() ? {'italic': true} : null);
            p.edit(change);
          case 2:
            final len = p.doc.length - 1;
            if (len > 2) {
              final at = rnd.nextInt(len - 1);
              final change = Delta();
              if (at > 0) change.retain(at);
              change.retain(min(3, len - at), {'bold': true});
              p.edit(change);
            }
          case 3:
            p.trySend(server);
        }
        // Véletlen késleltetéssel kapják meg a naplót.
        final r = peers[rnd.nextInt(peers.length)];
        if (r.seen < server.log.length) r.receive(server);
      }

      // Mindenki mindent elküld és megkap.
      var guard = 0;
      while (peers.any(
        (p) => p.client.hasPending || p.seen < server.log.length,
      )) {
        for (final p in peers) {
          while (p.seen < server.log.length) {
            p.receive(server);
          }
          p.trySend(server);
        }
        expect(guard++ < 1000, isTrue, reason: 'seed $seed nem állt le');
      }

      final first = peers.first.doc;
      for (final p in peers) {
        expect(p.doc, first, reason: 'seed $seed: ${p.name} eltér');
        expect(p.client.serverDocument, first, reason: 'seed $seed');
      }
      // Semmi nem veszett el (törlés nem volt; egy szó közepébe más is
      // beszúrhatott, ezért a hosszt és a betűk számát nézzük).
      final text = _text(first);
      final expected = 'Közös jegyzet\n${inserted.join()}';
      expect(text.length, expected.length, reason: 'seed $seed');
      expect(
        (text.split('')..sort()).join(),
        (expected.split('')..sort()).join(),
        reason: 'seed $seed',
      );
    }
  });

  test('újraszinkronizálás: a helyi különbség bufferbe kerül', () {
    final client = NoteOtClient(revision: 3, document: Delta()..insert('a\n'));
    client.reset(
      revision: 7,
      server: Delta()..insert('abc\n'),
      local: Delta()..insert('abXc\n'),
    );
    expect(client.revision, 7);
    expect(
      client.serverDocument.compose(client.buffer!),
      Delta()..insert('abXc\n'),
    );
  });
}
