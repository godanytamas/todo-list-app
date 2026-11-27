# Platformok futtatása

Előfeltétel: Flutter 3.50+ (Dart 3.14+), és a Firebase beállítva
([firebase-setup.md](firebase-setup.md)).

```bash
flutter pub get
flutter devices                 # elérhető eszközök
flutter run -d macos
flutter run -d ios              # szimulátor vagy csatlakoztatott iPhone
flutter run -d android
flutter run -d chrome           # web
flutter run -d windows          # csak Windows gépen
```

Az iOS és macOS buildhez Xcode, az Androidhoz Android Studio / SDK kell.
A natív függőségeket a Flutter a Swift Package Managerrel kezeli
(nincs `Podfile`).

## Kiadási buildek

```bash
flutter build macos --release
flutter build ipa --release
flutter build appbundle --release
flutter build web --release
flutter build windows --release
```

## Elrendezés

Az app reszponzív: 720 px szélesség felett (desktop, tablet) oldalsó
navigációs sáv, alatta (telefon) alsó navigációs sáv jelenik meg; a
feladatszerkesztő széles képernyőn párbeszédablak, telefonon alsó lap.

## Tesztek

```bash
flutter test                            # app tesztek
(cd packages/firebase_kit && flutter test)  # könyvtár tesztek
flutter analyze
```
