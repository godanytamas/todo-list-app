import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_kit/firebase_kit.dart';

import '../domain/subscription.dart';
import '../domain/tier.dart';

/// Az előfizetés olvasása (`subscriptions/{uid}`) és a próba indítása.
/// Az előfizetést csak a szerver (Cloud Functions) módosítja.
class SubscriptionRepository {
  SubscriptionRepository(UserScopedStore store)
    : _uid = store.uid,
      _col = store.rootCollection<Subscription>(
        'subscriptions',
        fromFirestore: (_, d) => fromMap(d),
        toFirestore: (_) => const {},
      );

  final String _uid;
  final TypedCollection<Subscription> _col;

  Stream<Subscription> watch() =>
      _col.watch(_uid).map((s) => s ?? Subscription.none);

  FirebaseFunctions get _fn =>
      FirebaseFunctions.instanceFor(region: 'europe-west1');

  /// 14 napos Pro próba (felhasználónként egyszer).
  Future<void> startTrial() => _fn.httpsCallable('startTrial').call<Object?>();

  /// Paddle fizetési link a csomaghoz (`pro.monthly`, `pro.yearly`,
  /// `team.monthly`, `team.yearly`; a csapatnál [teamId] csapatának
  /// fizetett helyeivel).
  Future<String> checkoutUrl(String plan, {String? teamId}) async {
    final res = await _fn.httpsCallable('createCheckout').call<Object?>({
      'plan': plan,
      'teamId': ?teamId,
    });
    final data = res.data;
    final url = data is Map ? data['url'] : null;
    if (url is! String || url.isEmpty) throw StateError('no-checkout-url');
    return url;
  }

  /// A Paddle ügyfélportál linkje (kártya, számlák, lemondás).
  Future<String> portalUrl({String? teamId}) async {
    final res = await _fn.httpsCallable('paddlePortal').call<Object?>({
      if (teamId != null) 'team': true,
      'teamId': ?teamId,
    });
    final data = res.data;
    final url = data is Map ? data['url'] : null;
    if (url is! String || url.isEmpty) throw StateError('no-portal-url');
    return url;
  }

  /// Csomagváltás arányos jóváírással: havi ↔ éves, vagy a csapat
  /// előfizetéséből saját Pro ([teamId] csapatáé, `pro.*` csomaggal).
  Future<void> changePlan(String plan, {String? teamId}) async {
    try {
      await _fn.httpsCallable('changePlan').call<Object?>({
        'plan': plan,
        'teamId': ?teamId,
      });
    } on FirebaseFunctionsException catch (e) {
      throw SubscriptionException(switch (e.message) {
        'same-plan' => SubscriptionError.samePlan,
        'already-subscribed' => SubscriptionError.alreadySubscribed,
        'no-subscription' => SubscriptionError.noSubscription,
        _ => SubscriptionError.other,
      });
    }
  }

  /// A fiók végleges törlése. Élő előfizetésnél a szerver elutasítja: azt
  /// a felhasználónak magának kell lemondania.
  Future<void> deleteAccount() async {
    try {
      await _fn.httpsCallable('deleteAccount').call<Object?>();
    } on FirebaseFunctionsException catch (e) {
      throw SubscriptionException(switch (e.message) {
        'cancel-subscription-first' => SubscriptionError.cancelFirst,
        'cancel-team-subscription-first' => SubscriptionError.cancelTeamFirst,
        _ => SubscriptionError.other,
      });
    }
  }

  static Subscription fromMap(Map<String, dynamic> d) => Subscription(
    tier: Tier.parse(d['tier']),
    tierUntil: FirestoreConverters.toDateTime(d['tierUntil']),
    source: d['source'] as String?,
    trialUsed: d['trialUsed'] as bool? ?? false,
    trialUntil: FirestoreConverters.toDateTime(d['trialUntil']),
    storageBytes: (d['storageBytes'] as num?)?.toInt() ?? 0,
    ownedProjects: (d['ownedProjects'] as num?)?.toInt() ?? 0,
    paddleStatus: d['paddleStatus'] as String?,
    cancelAtPeriodEnd: d['cancelAtPeriodEnd'] as bool? ?? false,
    currentPeriodEnd: FirestoreConverters.toDateTime(d['currentPeriodEnd']),
    hasPaddleCustomer: (d['paddleCustomerId'] as String?)?.isNotEmpty ?? false,
    teams: {
      for (final e in ((d['teams'] as Map?) ?? const {}).entries)
        '${e.key}': '${e.value}',
    },
    teamTier: Tier.parse(d['teamTier']),
    teamTierUntil: FirestoreConverters.toDateTime(d['teamTierUntil']),
    proEver: d['proEver'] as bool? ?? false,
  );
}

enum SubscriptionError {
  samePlan,
  alreadySubscribed,
  noSubscription,
  cancelFirst,
  cancelTeamFirst,
  other,
}

class SubscriptionException implements Exception {
  const SubscriptionException(this.error);

  final SubscriptionError error;

  @override
  String toString() => 'SubscriptionException($error)';
}
