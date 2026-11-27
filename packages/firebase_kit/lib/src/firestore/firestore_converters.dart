import 'package:cloud_firestore/cloud_firestore.dart';

/// Segédfüggvények a Firestore és a Dart típusok közötti átalakításhoz.
abstract final class FirestoreConverters {
  static DateTime? toDateTime(Object? value) => switch (value) {
        Timestamp t => t.toDate(),
        DateTime d => d,
        String s => DateTime.tryParse(s),
        int ms => DateTime.fromMillisecondsSinceEpoch(ms),
        _ => null,
      };

  static Timestamp? fromDateTime(DateTime? value) =>
      value == null ? null : Timestamp.fromDate(value);

  static List<String> toStringList(Object? value) =>
      value is List ? value.whereType<String>().toList() : const [];

  static List<Map<String, dynamic>> toMapList(Object? value) => value is List
      ? value
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList()
      : const [];

  /// Szerver oldali időbélyeg (létrehozás / módosítás idejéhez).
  static FieldValue get serverTimestamp => FieldValue.serverTimestamp();
}
