import 'package:flutter/foundation.dart';

import '../../firebase_options.dart';
import '../router/app_router.dart';

/// Az app webes címe (megosztható linkekhez, pl. a kimutatás táblázatában).
/// Weben az aktuális cím, egyébként a Firebase Hosting alapcíme (ugyanaz,
/// mint a meghívó e-mailekben).
String get appWebUrl => kIsWeb
    ? Uri.base.origin
    : 'https://${DefaultFirebaseOptions.web.projectId}.web.app';

/// Egy feladat megnyitható linkje.
String taskWebUrl(String taskId) => '$appWebUrl${AppRoutes.task(taskId)}';
