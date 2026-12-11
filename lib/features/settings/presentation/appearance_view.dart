import 'settings_heading.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/settings/app_preferences.dart';
import '../../../core/theme/app_font_sizes.dart';

/// Megjelenés: téma (rendszer / világos / sötét) és nyelv (rendszer /
/// angol / magyar).
class AppearanceView extends ConsumerWidget {
  const AppearanceView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final mode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider)?.languageCode ?? '';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SettingsHeading(l10n.themeTitle),
                Card(
                  clipBehavior: Clip.antiAlias,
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
                          hoverColor: AppTheme.cardHover(context),
                          value: ThemeMode.system,
                          secondary: const Icon(Icons.brightness_auto_outlined),
                          title: Text(l10n.themeSystem),
                          subtitle: Text(l10n.themeSystemHint),
                        ),
                        const Divider(indent: 16, endIndent: 16),
                        RadioListTile<ThemeMode>(
                          hoverColor: AppTheme.cardHover(context),
                          value: ThemeMode.light,
                          secondary: const Icon(Icons.light_mode_outlined),
                          title: Text(l10n.themeLight),
                        ),
                        const Divider(indent: 16, endIndent: 16),
                        RadioListTile<ThemeMode>(
                          hoverColor: AppTheme.cardHover(context),
                          value: ThemeMode.dark,
                          secondary: const Icon(Icons.dark_mode_outlined),
                          title: Text(l10n.themeDark),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SettingsHeading(l10n.languageTitle),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: RadioGroup<String>(
                    groupValue: locale,
                    onChanged: (code) {
                      if (code == null) return;
                      ref
                          .read(localeProvider.notifier)
                          .set(code.isEmpty ? null : Locale(code));
                    },
                    child: Column(
                      children: [
                        RadioListTile<String>(
                          hoverColor: AppTheme.cardHover(context),
                          value: '',
                          secondary: const Icon(Icons.language),
                          title: Text(l10n.languageSystem),
                          subtitle: Text(l10n.languageSystemHint),
                        ),
                        const Divider(indent: 16, endIndent: 16),
                        // A nyelvek a saját nevükön szerepelnek.
                        RadioListTile<String>(
                          hoverColor: AppTheme.cardHover(context),
                          value: 'en',
                          secondary: const _LangBadge('EN'),
                          title: const Text('English'),
                        ),
                        const Divider(indent: 16, endIndent: 16),
                        RadioListTile<String>(
                          hoverColor: AppTheme.cardHover(context),
                          value: 'hu',
                          secondary: const _LangBadge('HU'),
                          title: const Text('Magyar'),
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

/// Nyelvkód jelvény (zászló helyett, ami nem minden platformon jelenik meg).
class _LangBadge extends StatelessWidget {
  const _LangBadge(this.code);

  final String code;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 28,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        border: Border.all(color: scheme.outline),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        code,
        style: TextStyle(
          fontSize: AppFontSizes.shortcutKey,
          fontWeight: FontWeight.w700,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
