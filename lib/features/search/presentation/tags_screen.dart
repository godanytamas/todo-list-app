import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/empty_state.dart';
import '../../goals/presentation/daily_goal_chip.dart';
import '../../navigation/presentation/app_shell.dart';
import '../application/search_providers.dart';
import 'tag_cloud.dart';

/// Az összes használt címke, darabszámmal. Egy címkére kattintva a keresés
/// nyílik meg, arra a címkére szűrve.
class TagsScreen extends ConsumerWidget {
  const TagsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final usage = ref.watch(tagUsageProvider);
    return Scaffold(
      appBar: AppBar(
        leading: shellMenuButton(context),
        title: Text(l10n.tagsAllTitle),
        actions: appBarActions(),
      ),
      body: usage.isEmpty
          ? EmptyState(icon: Icons.sell_outlined, title: l10n.tagsEmpty)
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                TagCloud(
                  tags: usage,
                  showCounts: true,
                  onTap: (tag) => context.go(AppRoutes.search(tag: tag)),
                ),
              ],
            ),
    );
  }
}
