import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:math';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_quill/quill_delta.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'note_ot_client.dart';

/// Egy másik szerkesztő jelenléte a jegyzetben (név és kijelölés).
@immutable
class LivePresence {
  const LivePresence({
    required this.uid,
    required this.name,
    required this.start,
    required this.end,
  });

  final String uid;
  final String name;
  final int start;
  final int end;

  LivePresence moved(int start, int end) =>
      LivePresence(uid: uid, name: name, start: start, end: end);
}

/// A közös szerkesztés útvonalai a Realtime Database-ben.
///
/// `/live/{noteId}`:
/// - `checkpoint`: {rev, doc, epoch} – tömörített állapot egy sorszámnál
/// - `history/r0000000042`: {a: uid, i: opId, o: delta JSON, t} – napló
/// - `presence/{uid}`: {n: név, s, e: kijelölés, t}
/// - `editor`: {uid, n, t} – zárolt (titkosított) jegyzet szerkesztési zárja
///
/// `/noteAccess/{noteId}/{uid}: true` – ki férhet hozzá (Cloud Function írja
/// a Firestore jegyzet `access` mezője alapján).
abstract final class LivePaths {
  static String live(String noteId) => 'live/$noteId';
  static String revKey(int rev) => 'r${rev.toString().padLeft(10, '0')}';
  static int? parseRev(String? key) => key == null || !key.startsWith('r')
      ? null
      : int.tryParse(key.substring(1));
}

/// A tartós Firestore mentés (a jegyzet dokumentuma). Csak akkor ír, ha a
/// [rev] újabb a már elmentettnél.
typedef LiveSaver = Future<void> Function(int rev, Delta document);

/// Egy megnyitott (nem zárolt) jegyzet valós idejű közös szerkesztése.
///
/// - A változások a [NoteOtClient]-en át mennek; a kiküldés kötegelve
///   történik ([batchDelay]), egyszerre legfeljebb egy írás van úton.
/// - Minden [checkpointEvery]. sorszámnál a szerző tömörített állapotot ír
///   (`checkpoint`), és törli az egy körrel régebbi naplót.
/// - A végleges tartalmat a szerző menti a Firestore-ba ([saver]), a saját
///   változásai után [saveDelay] késleltetéssel és bezáráskor.
/// - Az el nem küldött helyi változások (például internet nélkül) az
///   eszközön is megmaradnak, és a következő megnyitáskor kimennek.
class NoteLiveSession {
  NoteLiveSession({
    required FirebaseDatabase database,
    required this.noteId,
    required this.uid,
    required this.name,
    required this.saver,
    required this.onRemoteChange,
    required this.currentDocument,
    this.prefs,
    this.batchDelay = const Duration(milliseconds: 600),
    this.saveDelay = const Duration(seconds: 2),
    this.checkpointEvery = 100,
  }) : _root = database.ref(LivePaths.live(noteId)),
       _clientId = _randomId();

  final String noteId;
  final String uid;
  final String name;
  final LiveSaver saver;

  /// Egy másik szerkesztő változása: a szerkesztőre alkalmazandó.
  final void Function(Delta change) onRemoteChange;

  /// A szerkesztő aktuális tartalma (újraszinkronizáláshoz).
  final Delta Function() currentDocument;
  final SharedPreferences? prefs;
  final Duration batchDelay;
  final Duration saveDelay;
  final int checkpointEvery;

  final DatabaseReference _root;
  final String _clientId;
  late NoteOtClient _client;
  bool _clientReady = false;

  StreamSubscription<DatabaseEvent>? _historySub;
  StreamSubscription<DatabaseEvent>? _presenceSub;
  final _waiting = SplayTreeMap<int, Map<Object?, Object?>>();
  Timer? _sendTimer;
  Timer? _saveTimer;
  Timer? _gapTimer;
  Timer? _presenceTimer;
  int _savedRev = -1;
  int _ownRev = -1;
  bool _sending = false;
  ({PendingOp op, Future<bool> result})? _inFlight;
  bool _disposed = false;
  bool _resyncing = false;
  ({int start, int end})? _selection;

  /// Van-e még a közös csatornára ki nem jutott saját változás (a fejléc
  /// szinkron jelzéséhez).
  final hasPendingChanges = ValueNotifier<bool>(false);

  final _presence = <String, LivePresence>{};
  final _presenceController = StreamController<List<LivePresence>>.broadcast();

  /// A többi jelenlévő szerkesztő (és kijelölésük, a helyi szöveghez
  /// igazítva).
  Stream<List<LivePresence>> get presence => _presenceController.stream;
  List<LivePresence> get presenceNow => _presence.values.toList();

  /// A szerkesztőben elvárt tartalom: a szerver állapota a még ki nem
  /// ment saját változásokkal.
  Delta get expectedDocument {
    final p = _client.pendingDelta;
    return p == null
        ? _client.serverDocument
        : _client.serverDocument.compose(p);
  }

  String get _pendingKey => 'livePending.$noteId';

  /// Belépés: a közös állapot betöltése (szükség esetén létrehozása a
  /// Firestore tartalomból). A visszatérési érték a szerkesztő kezdő
  /// tartalma.
  ///
  /// [epoch] a Firestore jegyzet `liveEpoch` mezője: ha a közös állapot
  /// más korszakból való (a jegyzetet közben zárolták, vagy a tartalom
  /// másképp változott), elölről kezdjük a Firestore tartalomból.
  Future<Delta> start({
    required Delta firestoreDocument,
    required int firestoreRev,
    required String epoch,
  }) async {
    _savedRev = firestoreRev;
    var checkpoint = await _loadCheckpoint();
    if (checkpoint != null && checkpoint.epoch != epoch) {
      await _root.update({'checkpoint': null, 'history': null});
      checkpoint = null;
    }
    checkpoint ??= await _createCheckpoint(
      firestoreDocument,
      firestoreRev,
      epoch,
    );

    _client = NoteOtClient(revision: checkpoint.rev, document: checkpoint.doc);
    _clientReady = true;
    final pending = _loadPending(epoch);
    var pendingApplied = pending == null;
    if (pending != null && pending.rev < checkpoint.rev) {
      // Túl régi alapra épül (a napló már törlődött): nem tudjuk
      // biztonságosan beilleszteni.
      debugPrint('NoteLiveSession: elavult helyi változás eldobva');
      pendingApplied = true;
    }
    void injectPending({required bool sentCommitted}) {
      final p = pending!;
      final delta = sentCommitted
          ? p.buffer
          : (p.sent == null
                ? p.buffer
                : (p.buffer == null ? p.sent : p.sent!.compose(p.buffer!)));
      if (delta != null) _client.applyLocal(delta);
      pendingApplied = true;
    }

    // A napló a checkpoint után. A helyi (el nem küldött) változásokat
    // annál a sorszámnál illesztjük be, amelyre épültek, így a későbbi
    // bejegyzések már hozzájuk igazodnak.
    final snap = await _root
        .child('history')
        .orderByKey()
        .startAt(LivePaths.revKey(checkpoint.rev + 1))
        .get();
    for (final child in snap.children) {
      final rev = LivePaths.parseRev(child.key);
      final value = child.value;
      if (rev == null || value is! Map || rev != _client.revision + 1) break;
      final opId = value['i'] as String? ?? '';
      final op = _decode(value['o']);
      if (!pendingApplied && pending!.rev == _client.revision) {
        if (pending.sentId != null && opId == pending.sentId) {
          // Az előző alkalommal elküldött változás mégis bekerült.
          _client.applyServer(rev, opId, op);
          injectPending(sentCommitted: true);
          continue;
        }
        injectPending(sentCommitted: false);
      }
      _client.applyServer(rev, opId, op);
    }
    if (!pendingApplied && pending!.rev == _client.revision) {
      injectPending(sentCommitted: false);
    } else if (!pendingApplied) {
      debugPrint('NoteLiveSession: helyi változás nem illeszthető be');
    }
    final initial = _client.pendingDelta == null
        ? _client.serverDocument
        : _client.serverDocument.compose(_client.pendingDelta!);

    _listenHistory();
    _listenPresence();
    final me = _root.child('presence/$uid');
    unawaited(me.onDisconnect().remove());
    _writePresence();
    if (_client.revision > _savedRev) _scheduleSave();
    if (_client.hasPending) _scheduleSend(immediate: true);
    _reportPending();
    return initial;
  }

  /// Helyi változás a szerkesztőben.
  void localChange(Delta change) {
    if (_disposed || change.isEmpty) return;
    _client.applyLocal(change);
    _transformPresence(change);
    _storePending();
    _scheduleSend();
  }

  /// A saját kijelölés változása (a többiek ezt látják kurzorként).
  void updateSelection(int start, int end) {
    if (_selection?.start == start && _selection?.end == end) return;
    _selection = (start: start, end: end);
    _presenceTimer ??= Timer(batchDelay, () {
      _presenceTimer = null;
      _writePresence();
    });
  }

  /// Bezárás: ami még nincs kint, egy utolsó körben kimegy; ami így sem
  /// jut ki (például nincs internet), az eszközön marad a következő
  /// megnyitásig. A végén a Firestore mentés is megtörténik.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _sendTimer?.cancel();
    _saveTimer?.cancel();
    _gapTimer?.cancel();
    _presenceTimer?.cancel();
    await _historySub?.cancel();
    await _presenceSub?.cancel();
    await _presenceController.close();
    if (!_clientReady) return;
    final me = _root.child('presence/$uid');
    unawaited(me.remove().catchError((Object _) {}));
    unawaited(me.onDisconnect().cancel().catchError((Object _) {}));

    Future<void> finish() async {
      final inFlight = _inFlight;
      if (inFlight != null) {
        final ok = await inFlight.result;
        if (ok && _client.outstanding?.id == inFlight.op.id) {
          _client.ackOutstanding();
          _ownRev = _client.revision;
        }
      }
      _client.sendFailed();
      final op = _client.takeForSend(_clientId);
      if (op != null && await _send(op, _client.revision)) {
        _client.ackOutstanding();
        _ownRev = _client.revision;
      }
    }

    await finish().timeout(const Duration(seconds: 4), onTimeout: () {});
    _storePending();
    if (_ownRev > _savedRev) {
      await _save(
        _client.revision,
        _client.serverDocument,
      ).timeout(const Duration(seconds: 4), onTimeout: () {});
    }
  }

  // --- Napló ---------------------------------------------------------------

  void _listenHistory() {
    _historySub = _root
        .child('history')
        .orderByKey()
        .startAt(LivePaths.revKey(_client.revision + 1))
        .onChildAdded
        .listen((event) {
          final rev = LivePaths.parseRev(event.snapshot.key);
          final value = event.snapshot.value;
          if (rev == null || value is! Map) return;
          if (rev <= _client.revision) return;
          _waiting[rev] = value;
          _drain();
        }, onError: (Object e) => debugPrint('NoteLiveSession: $e'));
  }

  void _drain() {
    while (_waiting.isNotEmpty && _waiting.firstKey()! <= _client.revision) {
      _waiting.remove(_waiting.firstKey());
    }
    while (_waiting.containsKey(_client.revision + 1)) {
      final rev = _client.revision + 1;
      final value = _waiting.remove(rev)!;
      final opId = value['i'] as String? ?? '';
      final wasMine = _client.outstanding?.id == opId;
      final Delta op;
      try {
        op = _decode(value['o']);
      } catch (e) {
        debugPrint('NoteLiveSession: hibás bejegyzés $rev: $e');
        unawaited(_resync());
        return;
      }
      final remote = _client.applyServer(rev, opId, op);
      if (wasMine) {
        _ownRev = rev;
        _storePending();
        _scheduleSave();
        if (rev % checkpointEvery == 0) unawaited(_writeCheckpoint(rev));
      } else if (remote != null && remote.isNotEmpty) {
        _transformPresence(remote);
        onRemoteChange(remote);
      }
    }
    _gapTimer?.cancel();
    if (_waiting.isNotEmpty) {
      // Hiányzik egy sorszám: rövid várakozás után újraszinkronizálunk.
      _gapTimer = Timer(const Duration(seconds: 5), () => _resync());
    }
    if (_client.hasPending) _scheduleSend(immediate: true);
    _reportPending();
  }

  Future<void> _resync() async {
    if (_resyncing || _disposed) return;
    _resyncing = true;
    try {
      await _historySub?.cancel();
      _waiting.clear();
      // Az úton lévő írás kimenetelét megvárjuk, különben kétszer kerülne
      // be a szövegbe.
      await _inFlight?.result;
      final checkpoint = await _loadCheckpoint();
      if (checkpoint == null || _disposed) return;
      var server = checkpoint.doc;
      var rev = checkpoint.rev;
      final snap = await _root
          .child('history')
          .orderByKey()
          .startAt(LivePaths.revKey(rev + 1))
          .get();
      for (final child in snap.children) {
        final r = LivePaths.parseRev(child.key);
        final v = child.value;
        if (r != rev + 1 || v is! Map) break;
        server = server.compose(_decode(v['o']));
        rev = r!;
      }
      if (_disposed) return;
      // A szerkesztő tartalma marad; a szerverhez képesti különbsége lesz
      // a még el nem küldött helyi változás.
      _client.reset(revision: rev, server: server, local: currentDocument());
      _storePending();
      _listenHistory();
      _scheduleSend(immediate: true);
    } catch (e) {
      debugPrint('NoteLiveSession: újraszinkronizálás sikertelen: $e');
    } finally {
      _resyncing = false;
    }
  }

  // --- Küldés --------------------------------------------------------------

  void _scheduleSend({bool immediate = false}) {
    if (_disposed || _sending) return;
    if (immediate && _client.outstanding != null) {
      _flush();
      return;
    }
    _sendTimer ??= Timer(batchDelay, () {
      _sendTimer = null;
      _flush();
    });
  }

  void _flush() {
    if (_disposed || _sending) return;
    final op = _client.takeForSend(_clientId);
    if (op == null) return;
    _sending = true;
    final base = _client.revision;
    final result = _send(op, base);
    _inFlight = (op: op, result: result);
    unawaited(
      result.then((ok) {
        _sending = false;
        if (identical(_inFlight?.result, result)) _inFlight = null;
        if (_disposed) return;
        _reportPending();
        if (!ok) {
          _client.sendFailed();
          // Ha közben más írt erre a sorszámra, annak beérkezése után
          // (transzformálva) újra próbáljuk; különben kicsit később.
          if (_client.revision != base) {
            _scheduleSend(immediate: true);
          } else {
            _sendTimer?.cancel();
            _sendTimer = Timer(const Duration(seconds: 2), () {
              _sendTimer = null;
              _flush();
            });
          }
        }
        // Sikernél a saját bejegyzés beérkezése viszi tovább az állapotot.
      }),
    );
  }

  /// A változás beírása a `base + 1` sorszámra, ha az még szabad.
  Future<bool> _send(PendingOp op, int base) async {
    final ref = _root.child('history/${LivePaths.revKey(base + 1)}');
    final data = {
      'a': uid,
      'i': op.id,
      'o': jsonEncode(op.delta.toJson()),
      't': ServerValue.timestamp,
    };
    try {
      final result = await ref.runTransaction((current) {
        if (current != null) return Transaction.abort();
        return Transaction.success(data);
      }, applyLocally: false);
      return result.committed;
    } catch (e) {
      debugPrint('NoteLiveSession: küldés sikertelen: $e');
      return false;
    }
  }

  // --- Tömörítés és mentés -------------------------------------------------

  Future<void> _writeCheckpoint(int rev) async {
    final doc = _client.serverDocument;
    try {
      final cp = _root.child('checkpoint');
      final result = await cp.runTransaction((current) {
        if (current is Map && ((current['rev'] as num?) ?? 0) >= rev) {
          return Transaction.abort();
        }
        return Transaction.success({
          'rev': rev,
          'doc': jsonEncode(doc.toJson()),
          'epoch': current is Map ? current['epoch'] ?? '' : '',
          't': ServerValue.timestamp,
        });
      }, applyLocally: false);
      if (!result.committed) return;
      // Az egy körrel korábbi napló már nem kell (a későn csatlakozók is
      // a legutóbbi checkpointtól töltenek).
      final old = await _root
          .child('history')
          .orderByKey()
          .endAt(LivePaths.revKey(rev - checkpointEvery))
          .get();
      final removal = {for (final c in old.children) 'history/${c.key}': null};
      if (removal.isNotEmpty) await _root.update(removal);
    } catch (e) {
      debugPrint('NoteLiveSession: checkpoint sikertelen: $e');
    }
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(saveDelay, () {
      _saveTimer = null;
      unawaited(_save(_client.revision, _client.serverDocument));
    });
  }

  Future<void> _save(int rev, Delta doc) async {
    if (rev <= _savedRev) return;
    _savedRev = rev;
    try {
      await saver(rev, doc);
    } catch (e) {
      debugPrint('NoteLiveSession: mentés sikertelen: $e');
    }
  }

  Future<({int rev, Delta doc, String epoch})?> _loadCheckpoint() async {
    final snap = await _root.child('checkpoint').get();
    return _parseCheckpoint(snap.value);
  }

  Future<({int rev, Delta doc, String epoch})> _createCheckpoint(
    Delta doc,
    int rev,
    String epoch,
  ) async {
    final result = await _root.child('checkpoint').runTransaction((current) {
      if (current != null) return Transaction.abort();
      return Transaction.success({
        'rev': rev,
        'doc': jsonEncode(doc.toJson()),
        'epoch': epoch,
        't': ServerValue.timestamp,
      });
    }, applyLocally: false);
    return _parseCheckpoint(result.snapshot.value) ??
        (rev: rev, doc: doc, epoch: epoch);
  }

  static ({int rev, Delta doc, String epoch})? _parseCheckpoint(Object? v) {
    if (v is! Map) return null;
    final rev = (v['rev'] as num?)?.toInt();
    if (rev == null) return null;
    try {
      return (
        rev: rev,
        doc: _decode(v['doc']),
        epoch: v['epoch'] as String? ?? '',
      );
    } catch (_) {
      return null;
    }
  }

  static Delta _decode(Object? json) {
    if (json is! String || json.isEmpty) return Delta();
    return Delta.fromJson(jsonDecode(json) as List);
  }

  // --- El nem küldött változások az eszközön ------------------------------

  void _reportPending() {
    if (!_disposed && _clientReady) {
      hasPendingChanges.value = _client.hasPending;
    }
  }

  void _storePending() {
    _reportPending();
    final p = prefs;
    if (p == null) return;
    final sent = _client.outstanding;
    final buffer = _client.buffer;
    if (sent == null && (buffer == null || buffer.isEmpty)) {
      unawaited(p.remove(_pendingKey));
      return;
    }
    unawaited(
      p.setString(
        _pendingKey,
        jsonEncode({
          'rev': _client.revision,
          'epoch': _epoch,
          'sid': sent?.id,
          's': sent == null ? null : jsonEncode(sent.delta.toJson()),
          'b': buffer == null ? null : jsonEncode(buffer.toJson()),
        }),
      ),
    );
  }

  String _epoch = '';

  ({int rev, String? sentId, Delta? sent, Delta? buffer})? _loadPending(
    String epoch,
  ) {
    _epoch = epoch;
    final raw = prefs?.getString(_pendingKey);
    if (raw == null) return null;
    try {
      final m = jsonDecode(raw) as Map;
      if (m['epoch'] != epoch) return null;
      return (
        rev: (m['rev'] as num).toInt(),
        sentId: m['sid'] as String?,
        sent: m['s'] == null ? null : _decode(m['s']),
        buffer: m['b'] == null ? null : _decode(m['b']),
      );
    } catch (_) {
      return null;
    }
  }

  // --- Jelenlét ------------------------------------------------------------

  void _writePresence() {
    if (_disposed) return;
    final s = _selection;
    unawaited(
      _root
          .child('presence/$uid')
          .set({
            'n': name,
            's': s?.start ?? -1,
            'e': s?.end ?? -1,
            't': ServerValue.timestamp,
          })
          .catchError((Object _) {}),
    );
  }

  void _listenPresence() {
    _presenceSub = _root.child('presence').onValue.listen((event) {
      final value = event.snapshot.value;
      _presence.clear();
      if (value is Map) {
        for (final entry in value.entries) {
          final id = entry.key as String;
          final v = entry.value;
          if (id == uid || v is! Map) continue;
          _presence[id] = LivePresence(
            uid: id,
            name: v['n'] as String? ?? '',
            start: (v['s'] as num?)?.toInt() ?? -1,
            end: (v['e'] as num?)?.toInt() ?? -1,
          );
        }
      }
      _emitPresence();
    }, onError: (Object e) => debugPrint('NoteLiveSession: $e'));
  }

  /// A többiek kurzora a helyi szövegben: amíg új pozíciót nem küldenek,
  /// a változásokkal együtt mozog.
  void _transformPresence(Delta change) {
    if (_presence.isEmpty) return;
    for (final key in _presence.keys.toList()) {
      final p = _presence[key]!;
      if (p.start < 0) continue;
      _presence[key] = p.moved(
        change.transformPosition(p.start, force: false),
        change.transformPosition(p.end, force: false),
      );
    }
    _emitPresence();
  }

  void _emitPresence() {
    if (!_presenceController.isClosed) {
      _presenceController.add(_presence.values.toList());
    }
  }

  static String _randomId() {
    final r = Random.secure();
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    return List.generate(12, (_) => chars[r.nextInt(chars.length)]).join();
  }
}
