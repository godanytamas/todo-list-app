// EZ A FÁJL HELYŐRZŐ.
//
// A valódi tartalmat a FlutterFire CLI generálja:
//
//   dart pub global activate flutterfire_cli
//   flutterfire configure
//
// A parancs felülírja ezt a fájlt. Részletek: docs/firebase-setup.md
import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => throw UnsupportedError(
        'A Firebase még nincs konfigurálva. Futtasd a `flutterfire configure` '
        'parancsot a projekt gyökerében (lásd docs/firebase-setup.md).',
      );
}
