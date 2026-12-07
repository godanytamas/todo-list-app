import 'dart:async';

import 'package:firebase_kit/firebase_kit.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';

/// Van-e kapcsolat a szerverrel (Firestore).
///
/// A saját profil dokumentum figyeléséből derül ki: ha a pillanatkép a
/// helyi gyorsítótárból jön, a Firestore nem éri el a szervert. Az offline
/// állapot csak néhány másodperc után érvényes (induláskor és rövid
/// megszakadáskor ne villogjon a jelzés); a visszatérés azonnali.
final onlineProvider = StreamProvider<bool>((ref) {
  if (ref.watch(currentUidProvider) == null) return Stream.value(true);
  final doc = ref.watch(userStoreProvider).userDoc;
  return debounceOffline(
    doc
        .snapshots(includeMetadataChanges: true)
        .map((s) => !s.metadata.isFromCache)
        .handleError((Object _) {}),
  );
});

/// A szerver által még vissza nem igazolt írások száma.
final pendingWritesProvider = StreamProvider<int>((ref) {
  final pending = SyncErrors.pending;
  final controller = StreamController<int>();
  void emit() => controller.add(pending.value);
  pending.addListener(emit);
  emit();
  ref.onDispose(() {
    pending.removeListener(emit);
    unawaited(controller.close());
  });
  return controller.stream;
});

/// Az [online] folyam, amelyben a `false` csak [delay] után jelenik meg (ha
/// közben nem jött `true`). Az első érték `true`.
Stream<bool> debounceOffline(
  Stream<bool> online, {
  Duration delay = const Duration(seconds: 3),
}) {
  late StreamController<bool> controller;
  StreamSubscription<bool>? sub;
  Timer? timer;
  bool? last;
  void emit(bool v) {
    if (v == last) return;
    last = v;
    controller.add(v);
  }

  controller = StreamController<bool>(
    onListen: () {
      emit(true);
      sub = online.listen(
        (v) {
          if (v) {
            timer?.cancel();
            timer = null;
            emit(true);
          } else {
            timer ??= Timer(delay, () {
              timer = null;
              emit(false);
            });
          }
        },
        onError: (Object _) {},
        onDone: () => controller.close(),
      );
    },
    onCancel: () {
      timer?.cancel();
      return sub?.cancel();
    },
  );
  return controller.stream;
}

/// Van-e még fel nem küldött (a szerver által vissza nem igazolt) helyi
/// változása a megadott dokumentumnak (pl. `notes/abc`).
///
/// A saját írások követéséből jön (`SyncErrors.pendingPaths`): a Firestore
/// `hasPendingWrites` jelzése egyes esetekben (pl. új dokumentumnál) nem
/// tisztult ki, és a jelző folyamatosan pörgött.
final docPendingProvider = StreamProvider.family<bool, String>((ref, path) {
  final paths = SyncErrors.pendingPaths;
  final controller = StreamController<bool>();
  void emit() => controller.add(paths.value.contains(path));
  paths.addListener(emit);
  emit();
  ref.onDispose(() {
    paths.removeListener(emit);
    unawaited(controller.close());
  });
  return controller.stream.distinct();
});

/// Hány képernyő kéri, hogy a felső szinkron sáv (offline, szinkronizálás)
/// ne jelenjen meg, mert maga mutatja az állapotot (pl. a jegyzet a
/// fejlécében). Az ütközés jelzése ilyenkor is látszik.
final syncBarHiddenProvider = NotifierProvider<SyncBarHidden, int>(
  SyncBarHidden.new,
);

class SyncBarHidden extends Notifier<int> {
  @override
  int build() => 0;

  void add(int delta) {
    // A képernyő a ProviderScope után is megszűnhet (pl. kilépéskor).
    if (!ref.mounted) return;
    state = (state + delta).clamp(0, 1 << 20);
  }
}

/// Egy képernyő által jelzett, a Firestore-on kívüli folyamatban lévő munka
/// egy dokumentumon (pl. a jegyzet közös csatornájára még ki nem jutott
/// változások).
final docLocalBusyProvider =
    NotifierProvider.family<DocLocalBusy, bool, String>(DocLocalBusy.new);

class DocLocalBusy extends Notifier<bool> {
  DocLocalBusy(this.path);

  final String path;

  @override
  bool build() => false;

  void set(bool busy) {
    if (ref.mounted) state = busy;
  }
}
