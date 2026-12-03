import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../../core/config/push_config.dart';
import '../data/notifications_repository.dart';

/// Push értesítések (Firebase Cloud Messaging) az eszközön: engedélykérés,
/// a token regisztrálása a felhasználó eszközei közé, előtérben érkező
/// üzenetek továbbítása.
///
/// A küldést a szerver végzi (Cloud Function, lásd `functions/`), így
/// minden bejelentkezett eszköz megkapja az emlékeztetőt.
class PushService {
  PushService._();

  static final instance = PushService._();

  /// Az utolsó regisztráció eredménye (az Értesítések oldalon látszik):
  /// null = még nem futott, '' = sikeres, egyébként a hiba oka.
  final status = ValueNotifier<String?>(null);

  void Function(String title, String body, String? taskId)? _onForeground;
  void Function(String taskId)? _onOpenTask;
  void Function(String inviteId)? _onOpenInvite;
  StreamSubscription<String>? _tokenSub;
  StreamSubscription<RemoteMessage>? _openedSub;
  bool _initialHandled = false;
  StreamSubscription<RemoteMessage>? _messageSub;
  String? _token;

  /// Támogatott platform: Android, iOS, macOS, web (VAPID kulccsal).
  static bool get supported {
    if (kIsWeb) return webPushVapidKey.isNotEmpty;
    return switch (defaultTargetPlatform) {
      TargetPlatform.android ||
      TargetPlatform.iOS ||
      TargetPlatform.macOS => true,
      _ => false,
    };
  }

  static String get _platform =>
      kIsWeb ? 'web' : defaultTargetPlatform.name.toLowerCase();

  /// Bejelentkezés után: engedély kérése és a token regisztrálása. A hibákat
  /// (pl. nincs beállítva APNs) csendben elnyeli, a többi funkció működik.
  Future<void> start(
    NotificationsRepository repo, {
    void Function(String title, String body, String? taskId)? onForeground,
    void Function(String taskId)? onOpenTask,
    void Function(String inviteId)? onOpenInvite,
  }) async {
    if (!supported) return;
    if (onForeground != null) _onForeground = onForeground;
    if (onOpenTask != null) _onOpenTask = onOpenTask;
    if (onOpenInvite != null) _onOpenInvite = onOpenInvite;
    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        status.value = 'permission-denied';
        return;
      }
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
      // Apple platformon az FCM token csak az APNs token megérkezése után
      // kérhető le (különben „apns-token-not-set” hiba).
      if (!kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.iOS ||
              defaultTargetPlatform == TargetPlatform.macOS)) {
        String? apns;
        for (var i = 0; i < 20 && apns == null; i++) {
          apns = await messaging.getAPNSToken();
          if (apns == null) {
            await Future<void>.delayed(const Duration(milliseconds: 500));
          }
        }
        if (apns == null) {
          status.value = 'apns-token-not-set';
          return;
        }
      }
      // A klasszikus FCM tokent használjuk: ezt a szerver oldali Admin SDK
      // (sendEachForMulticast) biztosan kezeli.
      // ignore: deprecated_member_use
      final token = await messaging.getToken(
        vapidKey: kIsWeb ? webPushVapidKey : null,
      );
      if (token == null) {
        status.value = 'no-token';
        return;
      }
      _token = token;
      await repo.registerDevice(token, platform: _platform);
      status.value = '';
      await _tokenSub?.cancel();
      // ignore: deprecated_member_use
      _tokenSub = messaging.onTokenRefresh.listen((t) {
        _token = t;
        unawaited(repo.registerDevice(t, platform: _platform));
      });
      await _messageSub?.cancel();
      _messageSub = FirebaseMessaging.onMessage.listen((m) {
        final n = m.notification;
        if (n != null) {
          _onForeground?.call(n.title ?? '', n.body ?? '', _taskIdOf(m));
        }
      });
      // Értesítésre koppintva a hozzá tartozó feladat nyílik meg (az
      // üzenet `taskId` adatmezője alapján).
      await _openedSub?.cancel();
      _openedSub = FirebaseMessaging.onMessageOpenedApp.listen(_open);
      if (!_initialHandled) {
        _initialHandled = true;
        final initial = await messaging.getInitialMessage();
        if (initial != null) _open(initial);
      }
    } catch (e) {
      debugPrint('[push] nem elérhető: $e');
      status.value = '$e';
    }
  }

  static String? _taskIdOf(RemoteMessage m) {
    final id = m.data['taskId'];
    return id is String && id.isNotEmpty ? id : null;
  }

  void _open(RemoteMessage m) {
    final invite = m.data['inviteId'];
    if (invite is String && invite.isNotEmpty) {
      _onOpenInvite?.call(invite);
      return;
    }
    final id = _taskIdOf(m);
    if (id != null) _onOpenTask?.call(id);
  }

  /// Kijelentkezés előtt: az eszköz ne kapjon több értesítést.
  Future<void> stop(NotificationsRepository repo) async {
    await _tokenSub?.cancel();
    await _messageSub?.cancel();
    await _openedSub?.cancel();
    _openedSub = null;
    _tokenSub = null;
    _messageSub = null;
    final token = _token;
    _token = null;
    if (token == null) return;
    try {
      await repo.unregisterDevice(token);
      // ignore: deprecated_member_use
      await FirebaseMessaging.instance.deleteToken();
    } catch (e) {
      debugPrint('[push] leiratkozás sikertelen: $e');
    }
  }
}
