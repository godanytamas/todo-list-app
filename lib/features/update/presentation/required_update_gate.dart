import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/l10n/l10n.dart';
import '../application/required_update.dart';

/// Kritikus frissítésnél az app helyett egy panel jelenik meg, amin csak a
/// frissítés gomb van: amíg nincs frissítve, nem lehet továbblépni.
class RequiredUpdateGate extends ConsumerWidget {
  const RequiredUpdateGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storeUrl = ref.watch(requiredUpdateProvider);
    if (storeUrl == null) return child;
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      key: const Key('requiredUpdate'),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.system_update_rounded,
                    size: 64,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    l10n.updateRequiredTitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.updateRequiredMessage,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: const Key('requiredUpdateButton'),
                      icon: const Icon(Icons.open_in_new_rounded),
                      label: Text(l10n.updateRequiredButton),
                      onPressed: () => unawaited(
                        launchUrl(
                          Uri.parse(storeUrl),
                          mode: LaunchMode.externalApplication,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
