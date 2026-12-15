import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/dialogs.dart';

/// Lehet-e az appban előfizetést kínálni. Az áruházas platformokon (iOS,
/// Android, macOS) nem: ott csak semleges „Pro funkció” üzenet jelenik meg,
/// ár és link nélkül, mert az előfizetés csak weben köthető.
bool get subscriptionPurchaseAvailable =>
    kIsWeb ||
    switch (defaultTargetPlatform) {
      TargetPlatform.windows || TargetPlatform.linux => true,
      _ => false,
    };

/// „Pro funkció” üzenet. Telefonon alsó lap, széles képernyőn párbeszéd-
/// ablak. Weben és Windowson „Előfizetés” gombbal (az előfizetés oldalára
/// visz), az áruházas platformokon csak a semleges szöveggel.
Future<void> showProRequired(BuildContext context, String message) {
  final l10n = context.l10n;
  final purchase = subscriptionPurchaseAvailable;
  return showAdaptiveForm<void>(
    context,
    builder: (sheet) => AdaptiveForm(
      key: const Key('proRequired'),
      title: Row(
        spacing: 8,
        children: [
          Icon(
            Icons.workspace_premium_outlined,
            color: Theme.of(sheet).colorScheme.primary,
          ),
          Flexible(child: Text(l10n.proFeatureTitle)),
        ],
      ),
      content: Text(message),
      actions: [
        if (purchase)
          OutlinedButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(64, AppTheme.buttonHeight),
            ),
            onPressed: () => Navigator.pop(sheet),
            child: Text(l10n.commonCancel),
          ),
        FilledButton(
          key: const Key('proRequiredAction'),
          onPressed: () {
            Navigator.pop(sheet);
            if (purchase) context.go(AppRoutes.settingsSubscription);
          },
          child: Text(purchase ? l10n.subscribeButton : l10n.commonOk),
        ),
      ],
    ),
  );
}

/// Kis „PRO” címke a zárolt funkciók mellé.
class ProBadge extends StatelessWidget {
  const ProBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        'PRO',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: scheme.onPrimary,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
