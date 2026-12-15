# Arculat, ikonok és store képek

## Logó

Forrásfájlok: [`store/logo/`](../store/logo/)

| Fájl | Mire |
| --- | --- |
| `logo.svg` / `logo.png` | lekerekített logó (store, web, Windows, az appon belül) |
| `icon_square.*` | teli négyzetes ikon (iOS, Android legacy). Az iOS maga kerekít. |
| `icon_macos.*` | macOS ikon (margóval) |
| `icon_foreground.*` | Android adaptív ikon előtere (háttér: `#003049`) |

A motívum két szögletes zárójel, köztük egy narancs pipa: `[✓]`
(*Plotlane*). Flat design: egyszínű `#003049` háttér, fehér zárójelek,
narancs (`#F77F00`) pipa, átmenet, fény és árnyék nélkül. A felirat
Poppins SemiBold. A store képek háttere is ez a szín.

Az appon belül a `assets/branding/logo.png` jelenik meg (oldalmenü,
bejelentkezés) az `AppLogo` widgeten keresztül.

### Ikonok újragenerálása

```bash
dart run flutter_launcher_icons
```

A beállítás a [`flutter_launcher_icons.yaml`](../flutter_launcher_icons.yaml)
fájlban van. Figyelem: a generátor az `ios/Runner.xcodeproj/project.pbxproj`
fájlban az `ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS`
értékét `AppIcon`-ra írja; ezt állítsd vissza `YES`-re.

## Store képek

Kész képek: [`store/`](../store/)

```
store/
  logo/                     logó forrásfájlok
  app_store/app_icon_1024.png
  google_play/app_icon_512.png
  google_play/<nyelv>/feature_graphic_1024x500.png
  screenshots/<nyelv>/<eszköz>/NN_*.png   feltölthető képek
  screenshots/raw/...                     nyers app képernyőképek
```

| Eszköz mappa | Méret | Store |
| --- | --- | --- |
| `iphone_6.7` | 1290×2796 | App Store, iPhone 6.7"/6.9" |
| `ipad_12.9` | 2048×2732 | App Store, iPad 12.9"/13" |
| `mac` | 2880×1800 | Mac App Store |
| `android_phone` | 1080×1920 | Google Play, telefon |

Nyelvek: `hu`, `en`.

### Újragenerálás

A képek a valódi app UI-ból készülnek mintaadatokkal (nem kell hozzá
Firebase):

```bash
flutter test tool/store_screenshots/store_screenshots_test.dart --update-goldens
python3 tool/store_screenshots/compose.py    # Pillow kell: pip install pillow
```

A mintaadatok és a nézetek a `tool/store_screenshots/store_screenshots_test.dart`,
a feliratok a `compose.py` fájlban szerkeszthetők.
