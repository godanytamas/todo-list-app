import 'dart:async';

import 'package:firebase_kit/firebase_kit.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../../core/utils/names.dart';

/// A felhasználó neve külön vezeték- és keresztnévként. A `users/{uid}`
/// dokumentumban tároljuk, így minden eszközön ugyanaz.
class UserProfile {
  const UserProfile({this.firstName = '', this.lastName = ''});

  factory UserProfile.fromMap(Map<String, dynamic>? d) => UserProfile(
    firstName: (d?['firstName'] as String? ?? '').trim(),
    lastName: (d?['lastName'] as String? ?? '').trim(),
  );

  final String firstName;
  final String lastName;

  bool get isEmpty => firstName.isEmpty && lastName.isEmpty;

  /// Teljes név a nyelv szokása szerint: magyarul vezetéknév elöl.
  String fullName(String languageCode) {
    final parts = languageCode == 'hu'
        ? [lastName, firstName]
        : [firstName, lastName];
    return parts.where((p) => p.isNotEmpty).join(' ');
  }

  /// Megszólítás: a keresztnév; ha nincs külön megadva, a régi teljes
  /// névből becsüljük.
  String? greetingName(String? displayName, String languageCode) =>
      firstName.isNotEmpty ? firstName : firstNameOf(displayName, languageCode);
}

class UserProfileRepository {
  UserProfileRepository(this._store, this._auth);

  final UserScopedStore _store;
  final AuthService _auth;

  Stream<UserProfile> watch() =>
      _store.userDoc.snapshots().map((d) => UserProfile.fromMap(d.data()));

  /// Elmenti a nevet, és az Auth megjelenített nevét is frissíti
  /// (keresztnév elöl, nyelvfüggetlenül).
  Future<void> save(UserProfile p) async {
    await _store.mergeProfile({
      'firstName': p.firstName,
      'lastName': p.lastName,
    });
    await _auth.updateDisplayName(p.fullName('en'));
  }
}

final userProfileRepositoryProvider = Provider<UserProfileRepository>(
  (ref) => UserProfileRepository(
    ref.watch(userStoreProvider),
    ref.watch(authServiceProvider),
  ),
);

final userProfileProvider = StreamProvider<UserProfile>(
  (ref) => ref.watch(userProfileRepositoryProvider).watch(),
);
