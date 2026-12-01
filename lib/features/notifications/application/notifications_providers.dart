import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../search/application/search_providers.dart';
import '../../tasks/domain/todo_task.dart';
import '../data/notifications_repository.dart';
import '../domain/app_notification.dart';

final notificationsRepositoryProvider = Provider<NotificationsRepository>(
  (ref) => NotificationsRepository(ref.watch(userStoreProvider)),
);

final notificationsProvider = StreamProvider<List<AppNotification>>(
  (ref) => ref.watch(notificationsRepositoryProvider).watchAll(),
);

/// Olvasatlan értesítések száma (az oldalmenü jelvényéhez).
final unreadNotificationsProvider = Provider<int>(
  (ref) => (ref.watch(notificationsProvider).value ?? const [])
      .where((n) => !n.read)
      .length,
);

/// Push regisztráció engedélyezve (tesztekben kikapcsolható).
final pushEnabledProvider = Provider<bool>((_) => true);

/// A főképernyőn tartott értesítések: olvasatlanok, amelyek feladata még
/// nincs kész (a rendszerüzenetek az elolvasásukig maradnak).
final pendingNotificationsProvider = Provider<List<AppNotification>>((ref) {
  final unread = (ref.watch(notificationsProvider).value ?? const [])
      .where((n) => !n.read)
      .toList();
  if (unread.isEmpty) return const [];
  final done = {
    for (final t in ref.watch(allTasksProvider).value ?? const <TodoTask>[])
      if (t.isDone) t.id,
  };
  return unread
      .where((n) => n.taskId == null || !done.contains(n.taskId))
      .toList();
});
