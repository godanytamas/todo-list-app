import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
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
