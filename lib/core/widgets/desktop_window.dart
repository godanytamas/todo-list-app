import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:macos_window_utils/macos_window_utils.dart';

/// Az asztali (macOS) ablak beállításai.
///
/// macOS-en a natív fejléc átlátszó, a tartalom alá is benyúlik; a
/// magasságát és az ablak gombjainak helyét a natív kód igazítja. A fejlécet az app
/// rajzolja ([DesktopTitleBar]): logó, név, előfizetés jelvény és a napi cél
/// számláló. Az ablak gombjai (bezárás, kis méret, nagyítás) a helyükön
/// maradnak.
abstract final class DesktopWindow {
  /// A saját fejléc magassága (a MainFlutterWindow.swift is ezt használja).
  static const titleBarHeight = 52.0;

  /// Bal oldali hely az ablak gombjainak és utánuk némi térköz.
  static const trafficLightsInset = 92.0;

  /// Tesztekhez: a saját fejléc be/ki kapcsolása platformtól függetlenül.
  @visibleForTesting
  static bool? debugTitleBarOverride;

  /// Fut-e valóban macOS asztali appként (natív ablakkal).
  static bool get isNativeMacOS =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;

  /// Saját fejléc van-e: csak az asztali macOS appban.
  static bool get hasTitleBar => debugTitleBarOverride ?? isNativeMacOS;

  /// Az ablak natív beállítása (az app indítása előtt hívandó).
  static Future<void> setup() async {
    if (!isNativeMacOS) return;
    await WindowManipulator.initialize();
    await WindowManipulator.makeTitlebarTransparent();
    await WindowManipulator.enableFullSizeContentView();
    await WindowManipulator.hideTitle();
    // Natív eszköztár nincs: azzal a macOS jobban lekerekíti az ablak
    // sarkait. A fejléc magasságát és az ablak gombjainak helyét a
    // MainFlutterWindow.swift állítja be ([titleBarHeight]).
  }

  static const _menuChannel = MethodChannel('plotlane/app_menu');

  /// A natív alkalmazás menü „Beállítások…” pontja (⌘,) ezt hívja.
  static void onOpenSettings(VoidCallback open) {
    if (!isNativeMacOS) return;
    _menuChannel.setMethodCallHandler((call) async {
      if (call.method == 'openSettings') open();
    });
  }
}
