import 'package:flutter_quill/quill_delta.dart';

/// Egy elküldött, a szerver által még nem visszaigazolt változás.
class PendingOp {
  PendingOp(this.id, this.delta);

  /// Egyedi azonosító: erről ismerjük fel a saját változásunkat, amikor a
  /// szerver sorrendjében visszaérkezik.
  final String id;
  Delta delta;
}

/// A valós idejű közös szerkesztés kliens oldali állapotgépe (operational
/// transformation, a Firepad / Google Docs elve szerint).
///
/// A szerver (Realtime Database) egy sorszámozott változásnaplót tárol:
/// minden bejegyzés az előző sorszámú állapotra épül. A kliens egyszerre
/// legfeljebb egy változást tart „úton” ([outstanding]); a közben gépelt
/// szöveg a [buffer]-be gyűlik, és a visszaigazolás után megy ki egyben
/// (így fél-egy másodpercenként legfeljebb egy írás történik).
///
/// Ha másik szerkesztő változása érkezik, a saját, még el nem fogadott
/// változásainkat és a beérkezőt egymáshoz igazítjuk (transform), így
/// mindenki ugyanarra a szövegre jut, és senki módosítása nem vész el.
///
/// Az osztály nem tud a hálózatról: a [NoteLiveSession] hívja, ezért
/// önmagában tesztelhető.
class NoteOtClient {
  NoteOtClient({required this.revision, required Delta document})
    : serverDocument = document;

  /// Az utolsó, a szerverről ismert (és alkalmazott) sorszám.
  int revision;

  /// A dokumentum a [revision] sorszámnál (a saját, el nem fogadott
  /// változások nélkül).
  Delta serverDocument;

  /// Az úton lévő (elküldött, vissza nem igazolt) változás.
  PendingOp? outstanding;

  /// A még el nem küldött helyi változások.
  Delta? buffer;

  /// Melyik sorszámra küldtük ki utoljára az [outstanding]-ot.
  int? sentFor;

  var _seq = 0;

  bool get hasPending => outstanding != null || buffer != null;

  /// A még nem mentett saját változások összesítve (a [revision]-ra
  /// építve).
  Delta? get pendingDelta {
    final o = outstanding?.delta;
    final b = buffer;
    if (o == null) return b;
    return b == null ? o : o.compose(b);
  }

  /// Helyi (a szerkesztőben történt) változás.
  void applyLocal(Delta change) {
    if (change.isEmpty) return;
    buffer = buffer == null ? change : buffer!.compose(change);
  }

  /// A buffer kiküldésre jelölése, ha nincs úton lévő változás. A
  /// visszatérési érték a küldendő változás (vagy null).
  PendingOp? takeForSend(String clientId) {
    if (outstanding == null) {
      final b = buffer;
      if (b == null || b.isEmpty) {
        buffer = null;
        return null;
      }
      outstanding = PendingOp('$clientId-${_seq++}', b);
      buffer = null;
    }
    if (sentFor == revision) return null; // már úton van erre a sorszámra
    sentFor = revision;
    return outstanding;
  }

  /// Az úton lévő változás bekerült a naplóba (`revision + 1` sorszámon),
  /// de a visszaigazolást nem várjuk meg (bezáráskor).
  void ackOutstanding() {
    final o = outstanding;
    if (o == null) return;
    revision += 1;
    serverDocument = serverDocument.compose(o.delta);
    outstanding = null;
    sentFor = null;
  }

  /// A küldés nem sikerült (más írt arra a sorszámra, vagy hálózati hiba):
  /// a következő [takeForSend] újra kiküldi.
  void sendFailed() => sentFor = null;

  /// A szerverről érkezett bejegyzés feldolgozása. A visszatérési érték a
  /// szerkesztőre alkalmazandó változás (saját változás visszaigazolásánál
  /// null).
  ///
  /// [rev] csak `revision + 1` lehet; a hívó gondoskodik a sorrendről.
  Delta? applyServer(int rev, String opId, Delta op) {
    assert(rev == revision + 1, 'Sorszám hiány: $revision → $rev');
    revision = rev;
    serverDocument = serverDocument.compose(op);
    final pending = outstanding;
    if (pending != null && pending.id == opId) {
      outstanding = null;
      sentFor = null;
      return null;
    }
    // Ha a mi változásunk erre a sorszámra ment ki, az biztosan elbukott.
    sentFor = null;

    var remote = op;
    if (pending != null) {
      // A szerver változása volt előbb: a miénk igazodik hozzá.
      final transformedPending = remote.transform(pending.delta, true);
      remote = pending.delta.transform(remote, false);
      pending.delta = transformedPending;
    }
    final b = buffer;
    if (b != null) {
      final transformedBuffer = remote.transform(b, true);
      remote = b.transform(remote, false);
      buffer = transformedBuffer;
    }
    return remote;
  }

  /// Teljes újraszinkronizálás (például ha hiányzik egy sorszám): az új
  /// szerver állapotra építve a helyi dokumentum és a szerver különbsége
  /// lesz a buffer.
  void reset({
    required int revision,
    required Delta server,
    required Delta local,
  }) {
    this.revision = revision;
    serverDocument = server;
    outstanding = null;
    sentFor = null;
    final diff = server.diff(local);
    buffer = diff.isEmpty ? null : diff;
  }
}
