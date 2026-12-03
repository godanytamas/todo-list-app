import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';

/// A Realtime Database alapértelmezett példánya (europe-west1). Ha a
/// `firebase_options.dart` már tartalmazza a címet (`flutterfire configure`
/// az adatbázis létrehozása után), az az irányadó.
const liveDatabaseUrl =
    'https://todo-list-app-93be7-default-rtdb.europe-west1.firebasedatabase.app';

final liveDatabaseProvider = Provider<FirebaseDatabase>((ref) {
  final app = Firebase.app();
  return FirebaseDatabase.instanceFor(
    app: app,
    databaseURL: app.options.databaseURL ?? liveDatabaseUrl,
  );
});

/// A közös szerkesztésben megjelenő saját név.
final liveDisplayNameProvider = Provider<String>((ref) {
  final user = ref.watch(authStateProvider).value;
  final name = user?.displayName?.trim();
  if (name != null && name.isNotEmpty) return name;
  final email = user?.email ?? '';
  return email.contains('@') ? email.split('@').first : email;
});

/// Hozzáférés a jegyzet valós idejű csatornájához: a Cloud Function a
/// Firestore jegyzet `access` mezője alapján beírja a jogosultakat a
/// Realtime Database-be (`noteAccess/{noteId}`).
final liveAccessProvider = Provider<LiveAccess>((ref) => LiveAccess());

class LiveAccess {
  final _granted = <String>{};

  Future<void> ensure(String noteId, {bool force = false}) async {
    if (!force && _granted.contains(noteId)) return;
    await FirebaseFunctions.instanceFor(region: 'europe-west1')
        .httpsCallable('joinLiveNote')
        .call<Object?>({'noteId': noteId});
    _granted.add(noteId);
  }

  /// Előbb próbálkozik; „permission-denied” hibánál kéri a hozzáférést, és
  /// újrapróbálja.
  Future<T> run<T>(String noteId, Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseException catch (e) {
      if (!_denied(e)) rethrow;
    } catch (e) {
      if (!'$e'.contains('permission')) rethrow;
    }
    await ensure(noteId, force: true);
    return action();
  }

  static bool _denied(FirebaseException e) =>
      e.code.contains('permission') || '${e.message}'.contains('ermission');
}
