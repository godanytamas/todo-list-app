import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../goals/application/daily_goal_providers.dart';
import '../../profile/application/user_profile.dart';

/// Az alkalmazás beállításai. Első szakasz: a napi cél (alapból 5); a
/// profilban tároljuk, így minden eszközön ugyanaz.
class GoalSettingsView extends ConsumerWidget {
  const GoalSettingsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final goal = ref.watch(dailyGoalProvider);
    void set(int v) =>
        unawaited(ref.read(userProfileRepositoryProvider).setDailyGoal(v));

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
                  key: const Key('dailyGoalSection'),
                  padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
                  child: Text(
                    l10n.settingsDailyGoalSection,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                    child: Row(
                      children: [
                        const Icon(Icons.track_changes_outlined),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.goalDailyTitle,
                                style: theme.textTheme.bodyLarge,
                              ),
                              Text(
                                l10n.goalDailyHint,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          key: const Key('goalLess'),
                          tooltip: '−',
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: goal <= UserProfile.minDailyGoal
                              ? null
                              : () => set(goal - 1),
                        ),
                        SizedBox(
                          width: 32,
                          child: Text(
                            '$goal',
                            key: const Key('goalValue'),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w500,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        IconButton(
                          key: const Key('goalMore'),
                          tooltip: '+',
                          icon: const Icon(Icons.add_circle_outline),
                          onPressed: goal >= UserProfile.maxDailyGoal
                              ? null
                              : () => set(goal + 1),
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
