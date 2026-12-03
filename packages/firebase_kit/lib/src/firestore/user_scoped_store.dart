import 'package:cloud_firestore/cloud_firestore.dart';

import 'typed_collection.dart';

/// A bejelentkezett felhasználó saját adatterülete:
/// `users/{uid}/{kollekció}`.
///
/// A biztonsági szabályok (lásd `firestore.rules`) csak a saját `users/{uid}`
/// ág olvasását/írását engedik, így a felhasználók adatai elkülönülnek.
class UserScopedStore {
  UserScopedStore({required this.uid, FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final String uid;
  final FirebaseFirestore _db;

  /// A Firestore példány (a közös, nem felhasználóhoz kötött kollekciókhoz).
  FirebaseFirestore get firestore => _db;

  /// Közös (gyökér szintű) kollekció, pl. a megosztható `projects`. A
  /// hozzáférést a szabályok a dokumentumok tagsága alapján döntik el.
  TypedCollection<T> rootCollection<T>(
    String name, {
    required DocDecoder<T> fromFirestore,
    required DocEncoder<T> toFirestore,
  }) =>
      TypedCollection<T>(
        reference: _db.collection(name),
        fromFirestore: fromFirestore,
        toFirestore: toFirestore,
      );

  DocumentReference<Map<String, dynamic>> get userDoc =>
      _db.collection('users').doc(uid);

  TypedCollection<T> collection<T>(
    String name, {
    required DocDecoder<T> fromFirestore,
    required DocEncoder<T> toFirestore,
  }) =>
      TypedCollection<T>(
        reference: userDoc.collection(name),
        fromFirestore: fromFirestore,
        toFirestore: toFirestore,
      );

  /// A felhasználói profil dokumentum egyesítő írása.
  Future<void> mergeProfile(Map<String, Object?> data) =>
      userDoc.set(data, SetOptions(merge: true));

  /// Atomikus kötegelt írás több kollekción keresztül.
  WriteBatch batch() => _db.batch();
}
