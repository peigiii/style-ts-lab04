# StyleTS

An Android Flutter app for saving outfits by aesthetic.

## Features

- Email registration and login.
- Seven aesthetics with a matching wardrobe accent colour.
- Camera capture with permission and app lifecycle handling.
- Outfit titles, notes, photo viewing and deletion confirmation.
- SQLite storage for accounts and JPEG photo BLOBs.
- Light and dark themes with the preference stored using FlutterSecureStorage and Android Keystore.
- Optional import of four bundled outfit examples with photo credits.

## Requirements

- Flutter 3.50.1 or newer with Dart 3.14.x.
- Android Studio with an Android SDK and a configured phone or emulator.
- Android 7.0 (API 24) or newer.
- Java 17 or newer.

## Run

```sh
flutter pub get
flutter devices
flutter run
```

Create an account, choose an aesthetic, and use **Add outfit** to take a photo and save an outfit. **Import 4 example outfits** adds optional examples to the selected category. The theme toggle is in the wardrobe header.

An emulator can display its virtual camera scene. To photograph clothing with a computer webcam, configure the emulator's camera as `Webcam0` in Android Studio Device Manager.

## Verify

```sh
flutter analyze
flutter test -j 1 -r expanded
flutter build apk --debug
```

The debug APK is generated at `build/app/outputs/flutter-apk/app-debug.apk`. Host database tests use SQLite FFI; Android uses sqflite. Test account details are fixtures only.

## Project files

- `lib/`: screens, models, themes, camera and SQLite services.
- `test/`: database, UI, theme, flow and example-import tests.
- `android/`: Android configuration and Gradle wrapper.
- `assets/example_outfits/`: optional example images and their source manifest.
- `tools/inspect_android.sql`: read-only database inspection query.

## Photo credits

Bundled example photos are provided under the Pexels License. Their source URLs and photographers are listed in [PHOTO_CREDITS.md](PHOTO_CREDITS.md). Imported examples are labelled in the outfit notes and are separate from camera captures.
