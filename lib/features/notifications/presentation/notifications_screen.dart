import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/actions_menu.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_width.dart';
import '../../../core/widgets/swipe_to_delete.dart';
import '../../goals/presentation/daily_goal_chip.dart';
import '../../navigation/presentation/app_shell.dart';
import '../../tasks/application/tasks_providers.dart';
import '../../tasks/presentation/widgets/task_editor_sheet.dart';
import '../application/notifications_providers.dart';
import '../application/push_service.dart';
import '../domain/app_notification.dart';

/// Az elküldött értesítések listája (minden eszközön ugyanaz). Egy
/// értesítésre koppintva olvasott lesz, és megnyílik a feladata.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  /// Típus szerinti szűrés (null: mind).
  NotificationKind? _filter;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final repo = ref.read(notificationsRepositoryProvider);
    final items = ref.watch(notificationsProvider);
    final unread = ref.watch(unreadNotificationsProvider);

    Future<void> open(AppNotification n) => openNotification(context, ref, n);

    return Scaffold(
      appBar: AppBar(
        leading: shellMenuButton(context),
        title: Text(l10n.navNotifications),
        actions: appBarActions([
          if ((items.value ?? const []).isNotEmpty)
            IconButton(
              key: const Key('deleteAllNotifications'),
              tooltip: l10n.notificationsDeleteAll,
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () async {
                final ok = await showConfirmDialog(
                  context,
                  title: l10n.notificationsDeleteAllTitle,
                  message: l10n.notificationsDeleteAllMessage,
                  confirmLabel: l10n.notificationsDeleteAll,
                  cancelLabel: l10n.commonCancel,
                );
                if (ok) unawaited(repo.deleteAll());
              },
            ),
          if (unread > 0)
            IconButton(
              key: const Key('markAllRead'),
              tooltip: l10n.notificationsMarkAllRead,
              icon: const Icon(Icons.done_all),
              onPressed: () =>
                  unawaited(repo.markAllRead(items.value ?? const [])),
            ),
        ]),
      ),
      body: PageGutterBuilder(
        builder: (context, gutter) => Column(
          children: [
            _PushStatusBanner(gutter: gutter),
            if ((items.value ?? const []).isNotEmpty)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: _KindFilter(
                  value: _filter,
                  gutter: gutter,
                  onChanged: (k) => setState(() => _filter = k),
                ),
              ),
            Expanded(
              child: AsyncValueView(
                value: items.whenData(
                  (all) => _filter == null
                      ? all
                      : all.where((n) => _matches(n.kind, _filter!)).toList(),
                ),
                data: (list) => list.isEmpty
                    ? EmptyState(
                        icon: Icons.notifications_none_rounded,
                        title: l10n.notificationsEmpty,
                      )
                    : ListView.separated(
                        padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 32),
                        itemCount: list.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, i) => SwipeToDelete(
                          key: ValueKey(list[i].id),
                          itemKey: list[i].id,
                          onDelete: () => unawaited(repo.delete(list[i].id)),
                          actions: [
                            SwipeAction(
                              key: Key('swipeRead-${list[i].id}'),
                              icon: list[i].read
                                  ? Icons.mark_email_unread_outlined
                                  : Icons.drafts_outlined,
                              label: list[i].read
                                  ? l10n.notificationsUnreadShort
                                  : l10n.notificationsReadShort,
                              color: AppColors.brand,
                              onTap: () => unawaited(
                                repo.setRead(list[i].id, !list[i].read),
                              ),
                            ),
                          ],
                          child: NotificationTile(
                            notification: list[i],
                            onTap: () => unawaited(open(list[i])),
                            onToggleRead: () => unawaited(
                              repo.setRead(list[i].id, !list[i].read),
                            ),
                            onDelete: () => unawaited(repo.delete(list[i].id)),
                          ),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Értesítés megnyitása: olvasottá teszi, és megnyitja a feladatát. A
/// főképernyőről is ezt használjuk.
Future<void> openNotification(
  BuildContext context,
  WidgetRef ref,
  AppNotification n,
) async {
  final l10n = context.l10n;
  final repo = ref.read(notificationsRepositoryProvider);
  if (!n.read) unawaited(repo.markRead(n.id));
  final messenger = ScaffoldMessenger.of(context);
  final notFound = l10n.notificationsTaskMissing;
  final taskId = n.taskId;
  // Meghívó: a meghívó oldala (elfogadás / elutasítás).
  final inviteId = n.inviteId;
  if (n.kind == NotificationKind.invite && inviteId != null) {
    unawaited(context.push(AppRoutes.invite(inviteId)));
    return;
  }
  // Projektről szóló üzenet (pl. elfogadott meghívó): a projekt oldala.
  final projectId = n.projectId;
  if (taskId == null && projectId != null) {
    context.go(AppRoutes.project(projectId));
    return;
  }
  // A rendszerüzenethez nem tartozik feladat.
  if (taskId == null && n.kind == NotificationKind.system) return;
  // A feladatot közvetlenül a tárolóból olvassuk: a keresés listája
  // ezen az oldalon még nincs betöltve, így abból nem találnánk meg.
  final task = taskId == null
      ? null
      : await ref.read(tasksRepositoryProvider).get(taskId);
  if (!context.mounted) return;
  if (task == null) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 10),
          persist: false,
          content: Text(notFound),
        ),
      );
    return;
  }
  await showTaskEditor(context, projectId: task.projectId, initial: task);
}

/// Ha ezen az eszközön nem sikerült a push regisztráció, itt látszik az
/// oka, és újra lehet próbálni.
class _PushStatusBanner extends ConsumerWidget {
  const _PushStatusBanner({required this.gutter});

  final double gutter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final push = PushService.instance;
    return ValueListenableBuilder<String?>(
      valueListenable: push.status,
      builder: (context, status, _) {
        if (!PushService.supported || status == null || status.isEmpty) {
          return const SizedBox.shrink();
        }
        final l10n = context.l10n;
        final scheme = Theme.of(context).colorScheme;
        return Container(
          key: const Key('pushStatus'),
          width: double.infinity,
          margin: EdgeInsets.fromLTRB(gutter, 8, gutter, 0),
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          decoration: BoxDecoration(
            color: scheme.errorContainer,
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          ),
          child: Row(
            children: [
              Icon(
                Icons.notifications_off_outlined,
                color: scheme.onErrorContainer,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  status == 'permission-denied'
                      ? l10n.notificationsDisabled
                      : l10n.pushSetupFailed(status),
                  style: TextStyle(color: scheme.onErrorContainer),
                ),
              ),
              TextButton(
                onPressed: () => unawaited(
                  push.start(ref.read(notificationsRepositoryProvider)),
                ),
                child: Text(l10n.commonRetry),
              ),
            ],
          ),
        );
      },
    );
  }
}

class NotificationTile extends StatelessWidget {
  const NotificationTile({
    super.key,
    required this.notification,
    required this.onTap,
    required this.onToggleRead,
    required this.onDelete,
  });

  final AppNotification notification;
  final VoidCallback onTap;

  /// Olvasott ↔ olvasatlan váltás.
  final VoidCallback onToggleRead;

  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final n = notification;
    final at = n.createdAt;
    final when = at == null
        ? ''
        : '${AppDates.friendly(at, context.l10n)} ${DateFormat.Hm().format(at)}';
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        hoverColor: AppTheme.cardHover(context),
        onTap: onTap,
        // Olvasott: más ikon (pipás / áthúzott), nem csak más szín.
        leading: Icon(
          kindIcon(n.kind, read: n.read),
          key: Key('notificationKind-${n.id}-${n.kind.name}'),
          color: n.read ? scheme.onSurfaceVariant : kindColor(n.kind, scheme),
        ),
        title: Text(
          n.title,
          style: TextStyle(
            fontWeight: n.read ? FontWeight.w400 : FontWeight.w600,
          ),
        ),
        subtitle: Text(
          [
            n.body,
            [
              kindLabel(n.kind, context.l10n),
              when,
            ].where((s) => s.isNotEmpty).join(' · '),
          ].where((s) => s.isNotEmpty).join('\n'),
        ),
        isThreeLine: n.body.isNotEmpty,
        // A törlés és az olvasott/olvasatlan váltás a „…” menüben.
        trailing: ActionsMenuButton(
          key: Key('notificationMenu-${n.id}'),
          actions: [
            MenuAction(
              key: Key('toggleRead-${n.id}'),
              icon: n.read
                  ? Icons.mark_email_unread_outlined
                  : Icons.drafts_outlined,
              label: n.read
                  ? context.l10n.notificationsMarkUnread
                  : context.l10n.notificationsMarkRead,
              onSelected: onToggleRead,
            ),
            MenuAction(
              key: Key('deleteNotification-${n.id}'),
              icon: Icons.delete_outline,
              label: context.l10n.notificationsDelete,
              onSelected: onDelete,
              destructive: true,
            ),
          ],
        ),
      ),
    );
  }
}

IconData kindIcon(NotificationKind k, {bool read = false}) => switch (k) {
  NotificationKind.scheduled =>
    read ? Icons.alarm_on_rounded : Icons.alarm_rounded,
  NotificationKind.recurring =>
    read ? Icons.published_with_changes_rounded : Icons.repeat_rounded,
  NotificationKind.system =>
    read ? Icons.mark_chat_read_outlined : Icons.campaign_rounded,
  NotificationKind.invite =>
    read ? Icons.group_outlined : Icons.group_add_outlined,
  NotificationKind.mention =>
    read ? Icons.chat_bubble_outline : Icons.alternate_email,
  NotificationKind.assigned =>
    read ? Icons.person_outline : Icons.assignment_ind_outlined,
};

Color kindColor(NotificationKind k, ColorScheme scheme) => switch (k) {
  NotificationKind.scheduled => scheme.primary,
  NotificationKind.recurring => AppColors.sky,
  NotificationKind.system => AppColors.accent,
  NotificationKind.invite => AppColors.sky,
  NotificationKind.mention => scheme.primary,
  NotificationKind.assigned => AppColors.accent,
};

String kindLabel(NotificationKind k, AppLocalizations l10n) => switch (k) {
  NotificationKind.scheduled => l10n.notifKindScheduled,
  NotificationKind.recurring => l10n.notifKindRecurring,
  NotificationKind.system => l10n.notifKindSystem,
  NotificationKind.invite => l10n.notifKindInvite,
  NotificationKind.mention => l10n.notifKindMention,
  NotificationKind.assigned => l10n.notifKindAssigned,
};

/// A szűrő illeszkedése: az ütemezett szűrőbe a visszatérő emlékeztetők
/// is beletartoznak.
bool _matches(NotificationKind kind, NotificationKind filter) =>
    filter == NotificationKind.scheduled
    ? kind == NotificationKind.scheduled || kind == NotificationKind.recurring
    : kind == filter;

/// Szűrés típus szerint: mind / ütemezett (visszatérővel) / rendszer /
/// meghívók.
class _KindFilter extends StatelessWidget {
  const _KindFilter({
    required this.value,
    required this.gutter,
    required this.onChanged,
  });

  /// A lista margója: a szűrők a lista szélétől kezdődnek.
  final double gutter;

  final NotificationKind? value;
  final ValueChanged<NotificationKind?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget chip(NotificationKind? k, String label) {
      final selected = value == k;
      return ChoiceChip(
        key: Key('notifFilter-${k?.name ?? 'all'}'),
        avatar: k == null
            ? null
            : Icon(
                kindIcon(k),
                size: 16,
                color: AppTheme.chipForeground(context, selected),
              ),
        label: Text(label),
        labelStyle: TextStyle(
          color: AppTheme.chipForeground(context, selected),
        ),
        showCheckmark: false,
        selected: selected,
        onSelected: (_) => onChanged(k),
      );
    }

    // A lista bal szélétől kezdődik.
    return SingleChildScrollView(
      key: const Key('notifFilters'),
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 0),
      child: Row(
        spacing: 8,
        children: [
          chip(null, l10n.notifFilterAll),
          chip(NotificationKind.scheduled, l10n.notifFilterScheduled),
          chip(NotificationKind.system, l10n.notifFilterSystem),
          chip(NotificationKind.invite, l10n.notifFilterInvite),
        ],
      ),
    );
  }
}
