import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../application/daily_goal_providers.dart';
import '../../../core/theme/app_font_sizes.dart';
import '../../../core/widgets/desktop_window.dart';

/// Napi cél számláló (pl. 3/5) a fejlécek jobb felső sarkában.
///
/// Változáskor csak a karika animál (kitöltődik), a szám azonnal vált. A
/// szélesség fix: a számjegyek egyforma szélesek, így a jelvény nem ugrál.
class DailyGoalChip extends ConsumerWidget {
  const DailyGoalChip({super.key});

  static const _reachedColor = AppColors.success;
  static const _duration = Duration(milliseconds: 450);
  static const _textStyle = TextStyle(
    fontWeight: FontWeight.w700,
    fontSize: AppFontSizes.dailyGoalCounter,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// A szöveg helye a leghosszabb várható értékhez (pl. „88/5”) mérve.
  static double _textWidth(BuildContext context, int done, int dailyGoal) {
    final digits = '${done > dailyGoal ? done : dailyGoal}'.length;
    final painter = TextPainter(
      text: TextSpan(
        text: '${'8' * digits}/$dailyGoal',
        style: DefaultTextStyle.of(context).style.merge(_textStyle),
      ),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = painter.width.ceilToDouble();
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final done = ref.watch(completedTodayProvider).value ?? 0;
    final dailyGoal = ref.watch(dailyGoalProvider);
    final reached = done >= dailyGoal;
    final color = reached ? _reachedColor : AppColors.accent;
    final l10n = context.l10n;

    return Tooltip(
      message: l10n.dailyGoalTooltip(dailyGoal),
      child: Semantics(
        label: l10n.dailyGoalSemantics(done, dailyGoal),
        excludeSemantics: true,
        child: Container(
          key: const Key('dailyGoal'),
          height: 32,
          padding: const EdgeInsets.only(left: 6, right: 12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppTheme.controlRadius),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.square(
                dimension: 22,
                child: AnimatedSwitcher(
                  duration: _duration,
                  transitionBuilder: (child, a) => ScaleTransition(
                    scale: CurvedAnimation(
                      parent: a,
                      curve: Curves.easeOutBack,
                    ),
                    child: FadeTransition(opacity: a, child: child),
                  ),
                  child: reached
                      ? Icon(
                          key: const ValueKey('reached'),
                          Icons.check_circle_rounded,
                          size: 22,
                          color: color,
                        )
                      : TweenAnimationBuilder<double>(
                          key: const ValueKey('progress'),
                          tween: Tween(end: done / dailyGoal),
                          duration: _duration,
                          curve: Curves.easeOutCubic,
                          builder: (_, value, _) => CircularProgressIndicator(
                            value: value,
                            strokeWidth: 3,
                            color: color,
                            backgroundColor: color.withValues(alpha: 0.2),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: _textWidth(context, done, dailyGoal),
                // A szám animáció nélkül vált; csak a karika animál.
                child: Text(
                  '$done/$dailyGoal',
                  textAlign: TextAlign.center,
                  style: _textStyle.copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Egy AppBar jobb oldali elemei, a végén a napi cél számlálóval, hogy az
/// minden képernyőn a jobb felső sarokban látsszon. Az asztali macOS appban
/// a számláló az ablak fejlécében van, ezért itt nincs.
List<Widget> appBarActions([List<Widget> actions = const []]) =>
    DesktopWindow.hasTitleBar
    ? [...actions, const SizedBox(width: 16)]
    : [
        ...actions,
        const SizedBox(width: 8),
        // A fejléc jobb felső sarkában (magasabb fejlécben sem középen).
        const Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: EdgeInsets.only(top: (kToolbarHeight - 32) / 2),
            child: DailyGoalChip(),
          ),
        ),
        const SizedBox(width: 16),
      ];
