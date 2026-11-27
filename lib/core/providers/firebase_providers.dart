import 'package:firebase_kit/firebase_kit.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A Firebase réteg (firebase_kit) bekötése a Riverpod függőségi fába.

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

/// A bejelentkezett felhasználó (vagy null) valós idejű folyama.
final authStateProvider = StreamProvider<AuthUser?>(
  (ref) => ref.watch(authServiceProvider).userChanges(),
);

/// A bejelentkezett felhasználó azonosítója.
final currentUidProvider = Provider<String?>(
  (ref) => ref.watch(authStateProvider.select((s) => s.value?.uid)),
);

/// A felhasználó saját Firestore adatterülete. Csak bejelentkezés után
/// használható (a router gondoskodik róla, hogy addig ne jusson ide a UI).
final userStoreProvider = Provider<UserScopedStore>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) {
    throw StateError('Nincs bejelentkezett felhasználó.');
  }
  return UserScopedStore(uid: uid);
});
