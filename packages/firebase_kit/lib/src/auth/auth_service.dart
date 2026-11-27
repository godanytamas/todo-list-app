import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

import 'auth_failure.dart';
import 'auth_user.dart';

/// Email/jelszó alapú hitelesítés a Firebase Auth fölött.
///
/// Minden hibát [AuthFailure]-ré alakít, így a hívó oldalnak nem kell a
/// Firebase kivételeit ismernie.
class AuthService {
  AuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  /// A [reloadUser] utáni friss állapot. A Firebase `userChanges` nem mindig
  /// jelez újratöltés után (pl. ha az email-címet egy másik eszközön
  /// erősítették meg), ezért ezt külön is továbbítjuk.
  final _reloaded = StreamController<AuthUser?>.broadcast();

  /// A felhasználó állapotának folyama (be/kijelentkezés, profilváltozás,
  /// újratöltés).
  Stream<AuthUser?> userChanges() {
    StreamSubscription<AuthUser?>? fromAuth;
    StreamSubscription<AuthUser?>? fromReload;
    late final StreamController<AuthUser?> out;
    out = StreamController<AuthUser?>(
      onListen: () {
        fromAuth = _auth
            .userChanges()
            .map((u) => u == null ? null : AuthUser.fromFirebase(u))
            .listen(out.add, onError: out.addError);
        fromReload = _reloaded.stream.listen(out.add);
      },
      onCancel: () async {
        await fromAuth?.cancel();
        await fromReload?.cancel();
      },
    );
    return out.stream.distinct();
  }

  AuthUser? get currentUser {
    final u = _auth.currentUser;
    return u == null ? null : AuthUser.fromFirebase(u);
  }

  Future<AuthUser> register({
    required String email,
    required String password,
    String? displayName,
  }) =>
      _guard(() async {
        final cred = await _auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        final user = cred.user!;
        if (displayName != null && displayName.trim().isNotEmpty) {
          await user.updateDisplayName(displayName.trim());
        }
        await user.sendEmailVerification();
        await user.reload();
        return AuthUser.fromFirebase(_auth.currentUser!);
      });

  Future<AuthUser> signIn({required String email, required String password}) =>
      _guard(() async {
        final cred = await _auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        return AuthUser.fromFirebase(cred.user!);
      });

  Future<void> sendPasswordResetEmail(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  Future<void> signOut() => _auth.signOut();

  Future<void> updateDisplayName(String name) => _guard(() async {
        await _requireUser().updateDisplayName(name.trim());
        await reloadUser();
      });

  /// Jelszócsere. A Firebase friss bejelentkezést kér, ezért előbb a
  /// [currentPassword]-del újrahitelesítünk.
  Future<void> updatePassword({
    required String currentPassword,
    required String newPassword,
  }) =>
      _guard(() async {
        await _reauthenticate(currentPassword);
        await _requireUser().updatePassword(newPassword);
      });

  /// Email-cím módosítása megerősítéssel: a Firebase egy megerősítő
  /// üzenetet küld az **új** címre, és csak annak jóváhagyása után cseréli
  /// le a címet. Addig a régi cím marad érvényben.
  Future<void> requestEmailChange({
    required String currentPassword,
    required String newEmail,
  }) =>
      _guard(() async {
        await _reauthenticate(currentPassword);
        await _requireUser().verifyBeforeUpdateEmail(newEmail.trim());
      });

  Future<void> resendEmailVerification() =>
      _guard(() => _requireUser().sendEmailVerification());

  /// Újratölti a felhasználót a szerverről (pl. email-megerősítés után),
  /// és a friss állapotot kiküldi a [userChanges] folyamba.
  Future<void> reloadUser() => _guard(() async {
        await _requireUser().reload();
        final u = _auth.currentUser;
        _reloaded.add(u == null ? null : AuthUser.fromFirebase(u));
      });

  Future<void> _reauthenticate(String password) async {
    final user = _requireUser();
    final email = user.email;
    if (email == null) throw const AuthFailure(AuthFailureCode.notSignedIn);
    await user.reauthenticateWithCredential(
      EmailAuthProvider.credential(email: email, password: password),
    );
  }

  User _requireUser() {
    final user = _auth.currentUser;
    if (user == null) throw const AuthFailure(AuthFailureCode.notSignedIn);
    return user;
  }

  Future<T> _guard<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure.fromFirebase(e);
    }
  }
}
