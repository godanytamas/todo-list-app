import 'package:alpha_todo/features/subscription/data/subscription_repository.dart';
import 'package:alpha_todo/features/subscription/domain/tier.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a lejárt fizetős csomag free', () {
    final now = DateTime(2026, 12, 7, 12);
    expect(effectiveTier(Tier.pro, null, now: now), Tier.pro);
    expect(effectiveTier(Tier.pro, DateTime(2026, 12, 8), now: now), Tier.pro);
    expect(
      effectiveTier(Tier.pro, DateTime(2026, 12, 7, 11), now: now),
      Tier.free,
    );
    expect(effectiveTier(Tier.free, null, now: now), Tier.free);
  });

  test('a korlátok táblázata', () {
    expect(Tier.free.limits.maxOwnedProjects, 3);
    expect(Tier.free.limits.uploads, isFalse);
    expect(Tier.free.limits.maxGuests, 0);
    expect(Tier.pro.limits.maxOwnedProjects, isNull);
    expect(Tier.pro.limits.maxFileBytes, 25 * 1024 * 1024);
    expect(Tier.pro.limits.storageQuotaBytes, 5 * 1024 * 1024 * 1024);
    expect(Tier.pro.limits.maxGuests, 3);
    expect(Tier.pro.limits.liveEditing && Tier.pro.limits.timeExport, isTrue);
  });

  test('ismeretlen csomagnév free', () {
    expect(Tier.parse('enterprise'), Tier.free);
    expect(Tier.parse(null), Tier.free);
    final sub = SubscriptionRepository.fromMap({
      'tier': 'pro',
      'source': 'trial',
      'trialUsed': true,
      'storageBytes': 1024,
    });
    expect(sub.effective, Tier.pro);
    expect(sub.onTrial, isTrue);
    expect(sub.storageBytes, 1024);
  });

  test('a csapat csomagja csak fiókszinten számít, a saját külön marad', () {
    final sub = SubscriptionRepository.fromMap({
      'tier': 'pro',
      'teams': {'t1': 'member', 't2': 'owner'},
      'teamTier': 'team',
    });
    expect(sub.effective, Tier.team);
    expect(sub.viaTeam, isTrue);
    expect(sub.limits.privateNotes, isTrue);
    // A személyes projektekre a saját Pro érvényes.
    expect(sub.ownEffective, Tier.pro);
    expect(sub.ownLimits.privateNotes, isFalse);
    expect(sub.teams, {'t1': 'member', 't2': 'owner'});
    final expired = SubscriptionRepository.fromMap({
      'tier': 'pro',
      'teamTier': 'team',
      'teamTierUntil': DateTime(2020),
    });
    expect(expired.effective, Tier.pro);
    expect(expired.viaTeam, isFalse);
  });

  test('próba: csak aki még sosem volt Pro', () {
    expect(
      SubscriptionRepository.fromMap({'tier': 'free'}).canStartTrial,
      isTrue,
    );
    expect(
      SubscriptionRepository.fromMap({'tier': 'free', 'proEver': true})
          .canStartTrial,
      isFalse,
    );
    expect(
      SubscriptionRepository.fromMap({'tier': 'free', 'trialUsed': true})
          .canStartTrial,
      isFalse,
    );
    // Csapattagként (saját Pro nélkül) kaphat próbát.
    expect(
      SubscriptionRepository.fromMap({
        'tier': 'free',
        'teams': {'t1': 'member'},
        'teamTier': 'team',
      }).canStartTrial,
      isTrue,
    );
  });

  test('a tevékenységnapló megőrzése csomagonként', () {
    expect(Tier.free.limits.activityRetentionDays, 30);
    expect(Tier.pro.limits.activityRetentionDays, 90);
    expect(Tier.team.limits.activityRetentionDays, 365);
    expect(higherTier(Tier.pro, Tier.team), Tier.team);
    expect(higherTier(Tier.pro, Tier.free), Tier.pro);
  });
}
