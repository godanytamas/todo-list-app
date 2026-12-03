import 'package:firebase_kit/firebase_kit.dart';

import '../domain/app_notification.dart';

/// Értesítések: `users/{uid}/notifications`. A Cloud Function írja őket,
/// az app csak olvasottnak jelöli. Az eszközök push tokenjei:
/// `users/{uid}/devices/{token}`.
class NotificationsRepository {
  NotificationsRepository(UserScopedStore store)
    : _col = store.collection<AppNotification>(
        'notifications',
        fromFirestore: _from,
        toFirestore: _to,
      ),
      _devices = store.collection<Map<String, Object?>>(
        'devices',
        fromFirestore: (_, d) => d,
        toFirestore: (d) => Map<String, dynamic>.from(d),
      );

  final TypedCollection<AppNotification> _col;
  final TypedCollection<Map<String, Object?>> _devices;

  /// A legutóbbiak elöl.
  Stream<List<AppNotification>> watchAll() => _col.watchAll(
    query: (q) => q.orderBy('createdAt', descending: true).limit(100),
  );

  Future<void> markRead(String id) => setRead(id, true);

  Future<void> setRead(String id, bool read) => _col.update(id, {'read': read});

  Future<void> markAllRead(Iterable<AppNotification> items) async {
    for (final n in items.where((n) => !n.read)) {
      await markRead(n.id);
    }
  }

  Future<void> delete(String id) => _col.delete(id);

  /// Az összes értesítés törlése (minden eszközön eltűnik).
  Future<void> deleteAll() => _col.deleteWhere((q) => q);

  /// Az eszköz push tokenjének regisztrálása (ide küld a szerver).
  Future<void> registerDevice(String token, {required String platform}) =>
      _devices.set(token, {
        'platform': platform,
        'updatedAt': FirestoreConverters.serverTimestamp,
      });

  Future<void> unregisterDevice(String token) => _devices.delete(token);

  static AppNotification _from(String id, Map<String, dynamic> d) =>
      AppNotification(
        id: id,
        title: d['title'] as String? ?? '',
        body: d['body'] as String? ?? '',
        taskId: d['taskId'] as String?,
        createdAt: FirestoreConverters.toDateTime(d['createdAt']),
        read: d['read'] as bool? ?? false,
        kind: NotificationKind.parse(d['kind'], taskId: d['taskId'] as String?),
        inviteId: d['inviteId'] as String?,
        projectId: d['projectId'] as String?,
      );

  static Map<String, dynamic> _to(AppNotification n) => {
    'title': n.title,
    'body': n.body,
    'taskId': n.taskId,
    'createdAt': FirestoreConverters.serverTimestamp,
    'read': n.read,
    'kind': n.kind.name,
  };
}
