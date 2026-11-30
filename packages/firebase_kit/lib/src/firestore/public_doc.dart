import 'package:cloud_firestore/cloud_firestore.dart';

/// Egy felhasználótól független (pl. `config/app`) dokumentum valós idejű
/// figyelése. Ha a Firebase nincs inicializálva (pl. tesztben), vagy az
/// olvasás nem sikerül, null értéket ad.
Stream<Map<String, dynamic>?> watchPublicDoc(
  String path, {
  FirebaseFirestore? firestore,
}) {
  try {
    final db = firestore ?? FirebaseFirestore.instance;
    return db
        .doc(path)
        .snapshots()
        .map((s) => s.data())
        .handleError((Object _) {});
  } catch (_) {
    return Stream.value(null);
  }
}
