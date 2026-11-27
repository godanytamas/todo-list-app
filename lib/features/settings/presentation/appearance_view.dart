import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/settings/app_preferences.dart';

/// Megjelenés: téma (rendszer / világos / sötét).
class AppearanceView extends ConsumerWidget {
  const AppearanceView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final mode = ref.watch(themeModeProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
                  child: Text(
                    l10n.themeTitle,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
                Card(
                  child: RadioGroup<ThemeMode>(
                    groupValue: mode,
                    onChanged: (m) {
                      if (m != null) {
                        ref.read(themeModeProvider.notifier).set(m);
                      }
                    },
                    child: Column(
                      children: [
                        RadioListTile<ThemeMode>(
                          value: ThemeMode.system,
                          secondary: const Icon(Icons.brightness_auto_outlined),
                          title: Text(l10n.themeSystem),
                          subtitle: Text(l10n.themeSystemHint),
                        ),
                        const Divider(indent: 16, endIndent: 16),
                        RadioListTile<ThemeMode>(
                          value: ThemeMode.light,
                          secondary: const Icon(Icons.light_mode_outlined),
                          title: Text(l10n.themeLight),
                        ),
                        const Divider(indent: 16, endIndent: 16),
                        RadioListTile<ThemeMode>(
                          value: ThemeMode.dark,
                          secondary: const Icon(Icons.dark_mode_outlined),
                          title: Text(l10n.themeDark),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
