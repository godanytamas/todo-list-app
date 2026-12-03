import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_quill/quill_delta.dart';
// A History nincs exportálva, de a Document.history felülírásához kell.
// ignore: implementation_imports
import 'package:flutter_quill/src/document/history.dart' as quill_history;

/// Quill dokumentum, amely minden változást azonnal (szinkron) jelez.
///
/// A `Document.changes` folyam aszinkron, így egy távoli változás
/// beérkezésekor még nem biztos, hogy minden helyi változásról tudunk. Az
/// előzmények (undo) kezelője viszont szinkron kapja meg a változásokat,
/// ezért azt cseréljük le.
///
/// Az előzmények közös szerkesztésre vannak állítva (`userOnly`): a
/// visszavonás csak a saját változásokat vonja vissza, a többiekéhez
/// igazítva.
class LiveDocument extends quill.Document {
  LiveDocument.fromDelta(super.delta) : super.fromDelta() {
    _history
      .._owner = this
      ..ready = true;
  }

  final _history = _LiveHistory();

  /// Helyi (a felhasználó által, a szerkesztőben végzett) változás.
  void Function(Delta change)? onLocalChange;

  @override
  quill_history.History get history => _history;

  /// Egy másik szerkesztő változásának alkalmazása (a helyi változásokat
  /// nem jelzi vissza, és a visszavonási előzményeket hozzáigazítja).
  void composeRemote(Delta change) {
    if (change.isEmpty) return;
    compose(change, quill.ChangeSource.remote);
  }

  void _handle(quill.DocChange change) {
    if (change.source == quill.ChangeSource.local) {
      onLocalChange?.call(change.change);
    }
  }
}

class _LiveHistory extends quill_history.History {
  _LiveHistory() : super(userOnly: true);

  bool ready = false;
  LiveDocument? _owner;

  @override
  void handleDocChange(quill.DocChange docChange) {
    if (ready) _owner?._handle(docChange);
    super.handleDocChange(docChange);
  }
}
