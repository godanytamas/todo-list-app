import 'dart:math';

import 'package:alpha_todo/features/notes/data/live/live_document.dart';
import 'package:alpha_todo/features/notes/data/live/note_ot_client.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_quill/quill_delta.dart';
import 'package:flutter_test/flutter_test.dart';

/// Egy szerkesztő: Quill vezérlő + élő dokumentum + OT kliens.
class _Editor {
  _Editor(this.name, Delta initial)
    : client = NoteOtClient(revision: 0, document: initial) {
    final doc = LiveDocument.fromDelta(initial)
      ..onLocalChange = client.applyLocal;
    controller = quill.QuillController(
      document: doc,
      selection: const TextSelection.collapsed(offset: 0),
    );
  }

  final String name;
  final NoteOtClient client;
  late final quill.QuillController controller;

  Delta get doc => controller.document.toDelta();
}

void main() {
  test(
    'Quill szerkesztések (sortörés, lista, félkövér, undo) összefésülése',
    () {
      for (var seed = 0; seed < 60; seed++) {
        final rnd = Random(seed);
        final initial = quill.Document.fromJson([
          {'insert': 'Első sor\nMásodik sor\n'},
        ]).toDelta();
        final log = <({String id, Delta op})>[];
        final eds = [for (var i = 0; i < 3; i++) _Editor('e$i', initial)];

        void receive(_Editor e) {
          final next = log[e.client.revision];
          final remote = e.client.applyServer(
            e.client.revision + 1,
            next.id,
            next.op,
          );
          if (remote != null && remote.isNotEmpty) {
            e.controller.compose(
              remote,
              e.controller.selection,
              quill.ChangeSource.remote,
            );
          }
        }

        void send(_Editor e) {
          final op = e.client.takeForSend(e.name);
          if (op == null) return;
          if (e.client.revision == log.length) {
            log.add((id: op.id, op: op.delta));
          } else {
            e.client.sendFailed();
          }
        }

        for (var step = 0; step < 80; step++) {
          final e = eds[rnd.nextInt(eds.length)];
          final c = e.controller;
          // A gépelési stílus (toggledStyle) a valódi szerkesztőben a kurzor
          // mozgatásakor törlődik; itt minden lépés előtt.
          c.toggledStyle = const quill.Style();
          final len = c.document.length - 1;
          final at = rnd.nextInt(len + 1);
          switch (rnd.nextInt(7)) {
            case 0:
            case 1:
              c.replaceText(
                at,
                0,
                '${e.name}$step',
                TextSelection.collapsed(offset: at),
              );
            case 2:
              c.replaceText(at, 0, '\n', TextSelection.collapsed(offset: at));
            case 3:
              if (len > 3) {
                final from = rnd.nextInt(len - 2);
                c.replaceText(
                  from,
                  2,
                  '',
                  TextSelection.collapsed(offset: from),
                );
              }
            case 4:
              // Csak nem üres tartomány (az üres a következő gépelés stílusát
              // állítaná, ami a teszt szempontjából érdektelen).
              if (len > 1) {
                final from = rnd.nextInt(len - 1);
                c.formatText(from, min(4, len - from), quill.Attribute.bold);
              }
            case 5:
              c.formatText(at, 0, quill.Attribute.ul);
            case 6:
              if (c.hasUndo) c.undo();
          }
          if (rnd.nextBool()) send(eds[rnd.nextInt(eds.length)]);
          final r = eds[rnd.nextInt(eds.length)];
          if (r.client.revision < log.length) receive(r);
        }

        var guard = 0;
        while (eds.any(
          (e) => e.client.hasPending || e.client.revision < log.length,
        )) {
          for (final e in eds) {
            while (e.client.revision < log.length) {
              receive(e);
            }
            send(e);
          }
          expect(guard++ < 1000, isTrue);
        }
        for (final e in eds) {
          expect(e.doc, eds.first.doc, reason: 'seed $seed: ${e.name}');
          expect(e.client.serverDocument, e.doc, reason: 'seed $seed');
        }
      }
    },
  );
}
