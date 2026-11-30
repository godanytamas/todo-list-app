import 'package:firebase_kit/firebase_kit.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../settings/presentation/about_view.dart';

/// Kötelező frissítés. A Firebase konzolban a `config/app` dokumentumban
/// platformonként megadható a minimum verzió, ami alatt az app nem
/// használható (csak kritikus frissítésnél kell emelni):
///
/// ```
/// config/app
///   minVersion: { ios: "1.3.0", android: "1.3.0" }
///   storeUrl:   { ios: "https://apps.apple.com/app/id…", android: "…" }
/// ```
final appConfigProvider = StreamProvider<Map<String, dynamic>?>(
  (ref) => watchPublicDoc('config/app'),
);

/// Az áruház alapértelmezett címe, ha a `storeUrl` nincs megadva.
const _defaultStoreUrls = {
  'android':
      'https://play.google.com/store/apps/details?id=com.godanytamas.alphaToDo',
  'ios': 'https://apps.apple.com/search?term=Alpha%20Plus',
  'macos': 'https://apps.apple.com/search?term=Alpha%20Plus',
};

String? _platformKey() {
  if (kIsWeb) return null;
  return switch (defaultTargetPlatform) {
    TargetPlatform.iOS => 'ios',
    TargetPlatform.android => 'android',
    TargetPlatform.macOS => 'macos',
    _ => null,
  };
}

/// Ha ezen az eszközön kötelező a frissítés, az áruház címe; különben null.
final requiredUpdateProvider = Provider<String?>((ref) {
  final platform = _platformKey();
  if (platform == null) return null;
  final config = ref.watch(appConfigProvider).value;
  final version = ref.watch(packageInfoProvider).value?.version;
  if (config == null || version == null) return null;
  final min = (config['minVersion'] as Map?)?[platform];
  if (min is! String || compareVersions(version, min) >= 0) return null;
  final url = (config['storeUrl'] as Map?)?[platform];
  return url is String && url.isNotEmpty ? url : _defaultStoreUrls[platform];
});

/// Verziók összehasonlítása („1.2.10” > „1.2.9”); a `+build` részt nem nézi.
int compareVersions(String a, String b) {
  List<int> parts(String v) => v
      .split('+')
      .first
      .split('.')
      .map((p) => int.tryParse(p.trim()) ?? 0)
      .toList();
  final x = parts(a);
  final y = parts(b);
  for (var i = 0; i < 3; i++) {
    final d = (i < x.length ? x[i] : 0) - (i < y.length ? y[i] : 0);
    if (d != 0) return d.sign;
  }
  return 0;
}
