import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/blob_decoration.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/settings/app_preferences.dart';
import '../../../../core/widgets/app_logo.dart';
import '../../../../core/widgets/breakpoints.dart';
import '../../../../core/widgets/choice_sheet.dart';

/// Középre igazított, keskeny kártya a hitelesítési képernyőkhöz.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.title,
    this.subtitle,
    required this.children,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            // Lágy díszítő foltok a sarkokban.
            BlobDecoration(
              color: AppColors.sky.withValues(alpha: 0.16),
              seed: 2,
              alignment: const Alignment(1.15, -1.1),
              scale: 0.8,
            ),
            BlobDecoration(
              color: AppColors.sun.withValues(alpha: 0.22),
              seed: 9,
              alignment: const Alignment(-1.2, 1.1),
              scale: 0.6,
            ),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: AppLogo(size: 72)),
                      const SizedBox(height: 16),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium,
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          subtitle!,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(height: 32),
                      ...children,
                    ],
                  ),
                ),
              ),
            ),
            // Nyelvválasztó már bejelentkezés előtt is.
            const PositionedDirectional(
              top: 8,
              end: 8,
              child: AuthLanguageButton(),
            ),
          ],
        ),
      ),
    );
  }
}

/// Nyelvválasztó a hitelesítési képernyők jobb felső sarkában.
class AuthLanguageButton extends ConsumerWidget {
  const AuthLanguageButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final current = Localizations.localeOf(context).languageCode;
    final chosen = ref.watch(localeProvider)?.languageCode ?? '';
    void select(String code) => ref
        .read(localeProvider.notifier)
        .set(code.isEmpty ? null : Locale(code));
    final choices = <Choice<String>>[
      (value: '', label: l10n.languageSystem, icon: null, key: null),
      // A nyelvek a saját nevükön szerepelnek.
      (value: 'en', label: 'English', icon: null, key: null),
      (value: 'hu', label: 'Magyar', icon: null, key: null),
    ];
    final label = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.language, size: 20),
          const SizedBox(width: 6),
          Text(current.toUpperCase()),
          const Icon(Icons.arrow_drop_down),
        ],
      ),
    );
    if (!Breakpoints.isWide(context)) {
      return InkWell(
        key: const Key('authLanguage'),
        borderRadius: BorderRadius.circular(8),
        onTap: () async {
          final code = await showChoiceSheet<String>(
            context,
            title: l10n.languageTitle,
            selected: chosen,
            choices: choices,
          );
          if (code != null) select(code);
        },
        child: label,
      );
    }
    return PopupMenuButton<String>(
      key: const Key('authLanguage'),
      tooltip: l10n.languageTitle,
      initialValue: chosen,
      onSelected: select,
      itemBuilder: (_) => [
        for (final c in choices)
          PopupMenuItem(value: c.value, child: Text(c.label)),
      ],
      child: label,
    );
  }
}

/// Hibaüzenet doboz.
class ErrorText extends StatelessWidget {
  const ErrorText(this.message, {super.key});

  final String? message;

  @override
  Widget build(BuildContext context) {
    if (message == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      ),
      child: Text(message!, style: TextStyle(color: scheme.onErrorContainer)),
    );
  }
}

class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    this.label,
    this.validator,
    this.onSubmitted,
    this.autofillHints = const [AutofillHints.password],
  });

  final TextEditingController controller;
  final String? label;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String> autofillHints;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: widget.controller,
    obscureText: _obscure,
    validator: widget.validator,
    autofillHints: widget.autofillHints,
    onFieldSubmitted: widget.onSubmitted,
    decoration: InputDecoration(
      labelText: widget.label ?? context.l10n.authPassword,
      prefixIcon: const Icon(Icons.lock_outline),
      suffixIcon: IconButton(
        icon: Icon(
          _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        ),
        onPressed: () => setState(() => _obscure = !_obscure),
      ),
    ),
  );
}
