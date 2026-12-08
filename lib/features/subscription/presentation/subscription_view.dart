import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/dialogs.dart';
import '../../settings/presentation/settings_heading.dart';
import '../../tasks/domain/task_attachment.dart' show formatFileSize;
import '../../team/application/team_providers.dart';
import '../../team/presentation/team_view.dart' show subscriptionErrorText;
import '../application/subscription_providers.dart';
import '../data/subscription_repository.dart' show SubscriptionException;
import '../domain/subscription.dart';
import '../domain/tier.dart';
import '../../../core/widgets/rich_text_editor.dart' show openExternalLink;
import 'pro_gate.dart';

/// Beállítások → Előfizetés: a jelenlegi csomag, lejárat, próba, a
/// korlátok kihasználtsága és a Pro funkciói. Áruházas platformon (iOS,
/// Android, macOS) nincs ár és vásárlási link.
class SubscriptionView extends ConsumerStatefulWidget {
  const SubscriptionView({super.key});

  @override
  ConsumerState<SubscriptionView> createState() => _SubscriptionViewState();
}

class _SubscriptionViewState extends ConsumerState<SubscriptionView> {
  bool _starting = false;

  /// Folyamatban lévő Paddle hívás (`pro.monthly`, `pro.yearly`, `portal`).
  String? _paddleBusy;

  /// Paddle fizetés vagy ügyfélportál megnyitása a böngészőben.
  Future<void> _openPaddle(String what) async {
    final l10n = context.l10n;
    final repo = ref.read(subscriptionRepositoryProvider);
    setState(() => _paddleBusy = what);
    try {
      final url = what == 'portal'
          ? await repo.portalUrl()
          : await repo.checkoutUrl(what);
      await openExternalLink(url);
    } on FirebaseFunctionsException catch (e) {
      if (mounted) {
        showSnack(
          context,
          e.message == 'already-subscribed'
              ? l10n.subscriptionAlreadyActive
              : l10n.subscriptionPaymentFailed,
        );
      }
    } catch (_) {
      if (mounted) showSnack(context, l10n.subscriptionPaymentFailed);
    } finally {
      if (mounted) setState(() => _paddleBusy = null);
    }
  }

  /// Havi ↔ éves váltás arányos jóváírással.
  Future<void> _changePlan() async {
    final l10n = context.l10n;
    final plan = await showAdaptiveSheet<String>(
      context,
      builder: (context) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              title: Text(
                l10n.subscriptionChangePlan,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              subtitle: Text(l10n.subscriptionChangePlanHint),
            ),
            const Divider(height: 1),
            ListTile(
              key: const Key('planPick-pro.monthly'),
              title: Text(l10n.subscriptionBuyMonthly),
              onTap: () => Navigator.pop(context, 'pro.monthly'),
            ),
            ListTile(
              key: const Key('planPick-pro.yearly'),
              title: Text(l10n.subscriptionBuyYearly),
              onTap: () => Navigator.pop(context, 'pro.yearly'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (plan == null || !mounted) return;
    setState(() => _paddleBusy = 'plan');
    try {
      await ref.read(subscriptionRepositoryProvider).changePlan(plan);
      if (mounted) showSnack(context, l10n.subscriptionPlanChanged);
    } on SubscriptionException catch (e) {
      if (mounted) showSnack(context, subscriptionErrorText(l10n, e.error));
    } catch (_) {
      if (mounted) showSnack(context, l10n.subscriptionPaymentFailed);
    } finally {
      if (mounted) setState(() => _paddleBusy = null);
    }
  }

  Future<void> _startTrial() async {
    final l10n = context.l10n;
    setState(() => _starting = true);
    try {
      await ref.read(subscriptionRepositoryProvider).startTrial();
      if (mounted) showSnack(context, l10n.subscriptionTrialStarted);
    } on FirebaseFunctionsException catch (e) {
      if (mounted) {
        showSnack(
          context,
          e.message == 'trial-used'
              ? l10n.subscriptionTrialUsed
              : l10n.shareErrorGeneric,
        );
      }
    } catch (_) {
      if (mounted) showSnack(context, l10n.shareErrorGeneric);
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final async = ref.watch(subscriptionProvider);
    final sub = async.value ?? Subscription.none;
    // A személyes projektekre a saját csomag érvényes; a csapatoké külön
    // látszik (a kettő egymástól függetlenül fizethető és mondható le).
    final tier = sub.ownEffective;
    final limits = tier.limits;
    final teams = ref.watch(myTeamsProvider).value ?? const [];
    final owned = ref.watch(ownedProjectCountProvider);
    final date = DateFormat.yMMMMd(l10n.localeName);
    final decimal = l10n.localeName.startsWith('hu') ? ',' : '.';
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: scheme.onSurfaceVariant,
    );

    final until = sub.tierUntil;
    final periodEnd = sub.currentPeriodEnd;
    final String validity = switch (tier) {
      Tier.free => l10n.subscriptionFreeForever,
      _ when sub.paddleActive && periodEnd != null && sub.cancelAtPeriodEnd =>
        l10n.subscriptionCancelledUntil(date.format(periodEnd)),
      _ when sub.paddleActive && periodEnd != null => l10n.subscriptionRenews(
        date.format(periodEnd),
      ),
      _ when until == null => l10n.subscriptionNoExpiry,
      _ when sub.onTrial => l10n.subscriptionTrialUntil(date.format(until)),
      _ => l10n.subscriptionValidUntil(date.format(until)),
    };

    Widget usage(String label, String value, [double? progress]) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
              Text(value, style: muted),
            ],
          ),
          if (progress != null) ...[
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: progress.clamp(0, 1).toDouble(),
              minHeight: 6,
              borderRadius: BorderRadius.circular(3),
            ),
          ],
        ],
      ),
    );

    final maxProjects = limits.maxOwnedProjects;
    final features = [
      (Icons.folder_copy_outlined, l10n.proFeatureProjects),
      (Icons.attach_file, l10n.proFeatureUploads),
      (Icons.group_add_outlined, l10n.proFeatureGuests),
      (Icons.edit_note_outlined, l10n.proFeatureLive),
      (Icons.file_download_outlined, l10n.proFeatureExport),
      (Icons.devices_outlined, l10n.proFeatureKeySync),
    ];
    final teamFeature = (Icons.groups_outlined, l10n.proFeatureTeam);

    return ListView(
      key: const Key('subscriptionView'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SettingsHeading(l10n.subscriptionCurrent),
                // Ha az előfizetés nem olvasható (pl. a szabályok még nincsenek
                // telepítve), ne tűnjön csendben ingyenesnek.
                if (async.hasError)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      l10n.commonError('${async.error}'),
                      key: const Key('subscriptionError'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.error,
                      ),
                    ),
                  ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          spacing: 12,
                          children: [
                            Icon(
                              tier.isPaid
                                  ? Icons.workspace_premium
                                  : Icons.workspace_premium_outlined,
                              color: scheme.primary,
                              size: 32,
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _tierName(l10n, tier) +
                                        (sub.onTrial
                                            ? ' · ${l10n.subscriptionTrial}'
                                            : ''),
                                    key: const Key('subscriptionTier'),
                                    style: theme.textTheme.titleLarge,
                                  ),
                                  Text(
                                    validity,
                                    key: const Key('subscriptionValidity'),
                                    style: muted,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Divider(height: 1),
                        const SizedBox(height: 6),
                        usage(
                          l10n.subscriptionProjects,
                          maxProjects == null
                              ? '$owned'
                              : '$owned / $maxProjects',
                          maxProjects == null ? null : owned / maxProjects,
                        ),
                        if (limits.uploads)
                          usage(
                            l10n.subscriptionStorage,
                            '${formatFileSize(sub.storageBytes, decimal: decimal)}'
                            ' / ${formatFileSize(limits.storageQuotaBytes, decimal: decimal)}',
                            sub.storageBytes / limits.storageQuotaBytes,
                          )
                        else
                          usage(
                            l10n.subscriptionStorage,
                            l10n.subscriptionNoUploads,
                          ),
                        if (maxProjects != null && owned > maxProjects) ...[
                          const SizedBox(height: 6),
                          Text(
                            l10n.subscriptionReadOnlyProjects(maxProjects),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.error,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (tier == Tier.free) ...[
                  const SizedBox(height: 12),
                  if (sub.canStartTrial)
                    FilledButton.icon(
                      key: const Key('subscriptionStartTrial'),
                      onPressed: _starting ? null : _startTrial,
                      icon: _starting
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.rocket_launch_outlined),
                      label: Text(l10n.subscriptionStartTrial),
                    )
                  else
                    Text(
                      l10n.subscriptionTrialUsed,
                      key: const Key('subscriptionTrialUsed'),
                      style: muted,
                    ),
                ],
                // Fizetés és kezelés csak weben/Windowson (áruházas
                // platformon nincs ár és link).
                if (subscriptionPurchaseAvailable) ...[
                  const SizedBox(height: 12),
                  if (sub.paddleActive ||
                      (sub.hasPaddleCustomer && tier.isPaid)) ...[
                    OutlinedButton.icon(
                      key: const Key('subscriptionManage'),
                      onPressed: _paddleBusy != null
                          ? null
                          : () => _openPaddle('portal'),
                      icon: _busyIcon('portal', Icons.open_in_new),
                      label: Text(l10n.subscriptionManage),
                    ),
                    if (sub.paddleActive) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        key: const Key('subscriptionChangePlan'),
                        onPressed: _paddleBusy != null ? null : _changePlan,
                        icon: _busyIcon('plan', Icons.swap_vert),
                        label: Text(l10n.subscriptionChangePlan),
                      ),
                    ],
                  ] else ...[
                    FilledButton.icon(
                      key: const Key('subscriptionBuyYearly'),
                      onPressed: _paddleBusy != null
                          ? null
                          : () => _openPaddle('pro.yearly'),
                      icon: _busyIcon('pro.yearly', Icons.workspace_premium),
                      label: Text(l10n.subscriptionBuyYearly),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      key: const Key('subscriptionBuyMonthly'),
                      onPressed: _paddleBusy != null
                          ? null
                          : () => _openPaddle('pro.monthly'),
                      icon: _busyIcon('pro.monthly', Icons.calendar_month),
                      label: Text(l10n.subscriptionBuyMonthly),
                    ),
                    if (sub.hasPaddleCustomer) ...[
                      const SizedBox(height: 4),
                      TextButton(
                        key: const Key('subscriptionInvoices'),
                        onPressed: _paddleBusy != null
                            ? null
                            : () => _openPaddle('portal'),
                        child: Text(l10n.subscriptionInvoices),
                      ),
                    ],
                  ],
                ],
                // A csapataim csomagja: a csapatprojektekre ez érvényes, a
                // saját előfizetéstől függetlenül.
                if (teams.isNotEmpty) ...[
                  SettingsHeading(l10n.subscriptionMyTeams),
                  Card(
                    child: Column(
                      children: [
                        for (final t in teams)
                          ListTile(
                            key: Key('subscriptionTeam-${t.id}'),
                            leading: Icon(
                              t.effective == Tier.team
                                  ? Icons.groups
                                  : Icons.groups_outlined,
                              color: scheme.primary,
                            ),
                            title: Text(t.name),
                            subtitle: Text(
                              t.effective == Tier.team
                                  ? (t.tierUntil == null
                                        ? l10n.tierTeam
                                        : '${l10n.tierTeam} · ${l10n.subscriptionValidUntil(date.format(t.tierUntil!))}')
                                  : l10n.teamNotActive,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(l10n.subscriptionTeamsSeparate, style: muted),
                ],
                SettingsHeading(l10n.subscriptionProIncludes),
                Card(
                  child: Column(
                    children: [
                      for (final (icon, text) in features)
                        ListTile(
                          dense: true,
                          leading: Icon(icon, color: scheme.primary),
                          title: Text(text),
                          trailing: tier.isPaid
                              ? Icon(Icons.check, color: scheme.primary)
                              : null,
                        ),
                      ListTile(
                        dense: true,
                        leading: Icon(teamFeature.$1, color: scheme.primary),
                        title: Text(teamFeature.$2),
                        trailing: sub.effective == Tier.team
                            ? Icon(Icons.check, color: scheme.primary)
                            : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(l10n.subscriptionFreeIncludes, style: muted),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _busyIcon(String what, IconData icon) => _paddleBusy == what
      ? const SizedBox.square(
          dimension: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        )
      : Icon(icon, size: 18);

  static String _tierName(AppLocalizations l10n, Tier tier) => switch (tier) {
    Tier.free => l10n.tierFree,
    Tier.pro => l10n.tierPro,
    Tier.team => l10n.tierTeam,
  };
}
