# Alpha Plus

Letisztult feladatkezelő Flutterben, Firebase háttérrel. Projektek, listák,
feladatok részfeladatokkal, címkékkel, sürgős jelöléssel és ismétlődéssel; a feladatok minden
eszközön valós időben szinkronizálódnak.

| Platform | Állapot |
| --- | --- |
| macOS desktop | ✅ első kör |
| iOS | ✅ első kör |
| Android | ✅ első kör |
| Windows desktop | 🧱 a szerkezet kész, még nincs tesztelve |
| Web | 🧱 a szerkezet kész, még nincs tesztelve |

## Gyors indulás

```bash
flutter pub get
dart pub global activate flutterfire_cli
flutterfire configure          # legenerálja a lib/firebase_options.dart-ot
flutter run -d macos           # vagy: -d ios, -d android
```

A Firebase projekt létrehozása és beállítása lépésről lépésre:
[docs/firebase-setup.md](docs/firebase-setup.md).

## Dokumentáció

Minden további leírás a [`docs/`](docs/) mappában van:

- [Firebase beállítása](docs/firebase-setup.md)
- [Platformok futtatása](docs/platforms.md)
- [Architektúra és kódszervezés](docs/architecture.md)
- [Adatmodell](docs/data-model.md)
- [firebase_kit könyvtár](docs/firebase-kit.md)
- [Funkciók és ismert korlátok](docs/features.md)
- [Arculat, ikonok, store képek](docs/branding.md)
