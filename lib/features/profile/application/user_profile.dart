import 'dart:async';

import 'package:firebase_kit/firebase_kit.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../../core/utils/names.dart';

/// A felhasználó neve külön vezeték- és keresztnévként. A `users/{uid}`
/// dokumentumban tároljuk, így minden eszközön ugyanaz.
class UserProfile {
  const UserProfile({
    this.firstName = '',
    this.lastName = '',
    this.dailyGoal = defaultDailyGoal,
  });

  factory UserProfile.fromMap(Map<String, dynamic>? d) => UserProfile(
    firstName: (d?['firstName'] as String? ?? '').trim(),
    lastName: (d?['lastName'] as String? ?? '').trim(),
    dailyGoal: ((d?['dailyGoal'] as num?)?.toInt() ?? defaultDailyGoal).clamp(
      minDailyGoal,
      maxDailyGoal,
    ),
  );

  static const defaultDailyGoal = 5;
  static const minDailyGoal = 1;
  static const maxDailyGoal = 50;

  final String firstName;
  final String lastName;

  /// Napi cél: ennyi feladatot / részfeladatot szeretnénk naponta elvégezni.
  final int dailyGoal;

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

  Future<void> setDailyGoal(int goal) => _store.mergeProfile({
    'dailyGoal': goal.clamp(UserProfile.minDailyGoal, UserProfile.maxDailyGoal),
  });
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
