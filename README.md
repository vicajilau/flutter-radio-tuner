<p align="center">
  <img src=".github/assets/app_icon.png" width="160" alt="Las Fuesas Logo" />
</p>

<p align="center">
  <a href="https://github.com/vicajilau/flutter-radio-tuner/actions/workflows/ci.yml">
    <img src="https://github.com/vicajilau/flutter-radio-tuner/actions/workflows/ci.yml/badge.svg" alt="Flutter CI" />
  </a>
</p>

# Las Fuesas - Flutter Radio Tuner

A Flutter app for Android and iOS to discover and listen to live radio stations from around the world, using the community-driven [Radio Browser](https://www.radio-browser.info) directory.

---

## 📻 Features

*   Popular stations, search by name, and filters by genre and country.
*   Favorites with drag-and-drop reordering.
*   Recently played stations. Hold one to remove it or to mark it as favorite.
*   Background playback with notification and lock screen controls.
*   Current song title, when the station sends it.
*   Sleep timer (5 to 60 minutes) that fades the volume out.
*   Recovery after network drops and stream failures.
*   An illustrated design, by day in the light theme and by night in the dark one.
*   Night screen to fall asleep to: rain, thunder, campfire, stream, wind, frogs, crickets and owls, combined at the volume you give each one. The landscape itself is the control, and the moon sets the timer. Mixes can be saved, with their volumes, and named; the last one and the timer are remembered; sounds fade in and out. The radio stays silent while it is open.
*   Frogs by day and crickets by night that sing while the radio plays and sleep while it does not.
*   English and Spanish.

### Data Fetching
On boot the app asks `https://all.api.radio-browser.info/json/servers` for the available mirrors and picks one at random, rotating to the next one if a request fails. If the list cannot be fetched, it uses a built-in set of mirrors. Popular stations, genres and countries are cached on the device, so the last results show up right away, and an old copy is used when no mirror answers.

---

## 📦 Main Dependencies

| Package | Used for |
| --- | --- |
| [just_audio](https://pub.dev/packages/just_audio) | Streaming and playback state |
| [audio_service](https://pub.dev/packages/audio_service) | Foreground service, notification and lock screen controls |
| [audio_session](https://pub.dev/packages/audio_session) | Audio focus and interruptions |
| [flutter_volume_controller](https://pub.dev/packages/flutter_volume_controller) | Keeping the volume slider in sync with the system volume |
| [flutter_riverpod](https://pub.dev/packages/flutter_riverpod) | State management and dependency injection |
| [dio](https://pub.dev/packages/dio) | Requests to the Radio Browser API |
| [connectivity_plus](https://pub.dev/packages/connectivity_plus) | Detecting network loss and recovery |
| [hive_ce](https://pub.dev/packages/hive_ce) | Favorites, history, settings and API cache |
| [material_ui](https://pub.dev/packages/material_ui) | Material widgets |
| [google_fonts](https://pub.dev/packages/google_fonts) | Fredoka and Nunito typefaces |
| [shimmer](https://pub.dev/packages/shimmer) | Loading placeholders |
| [url_launcher](https://pub.dev/packages/url_launcher) | Opening a station's website |

`flutter_volume_controller` is temporarily overridden with a [fork](https://github.com/vicajilau/flutter_volume_controller) until [this fix](https://github.com/yosemiteyss/flutter_volume_controller/pull/107) is released.

---

## 📂 Project Architecture

The app follows the repository pattern, with services injected through Riverpod providers. Widgets talk to providers, providers to the station repository and the services, and only the services know about HTTP and storage. The radio and the night sounds never talk to each other: an audio coordinator decides who sounds, and what the system shows.

```
lib/
├── main.dart           # Initialization and app entry point
├── core/
│   ├── di/             # Riverpod providers for services and repositories
│   ├── repositories/   # Stations, tags and countries from the directory
│   ├── services/       # API, mirrors and cache, storage, audio coordinator, night sounds, volume, network and timers
│   └── theme/          # Colors, typography and the illustration
├── l10n/               # Translations (ARB files and generated code)
├── models/             # Station, country, night sounds, saved mixes and the JSON type
├── providers/          # Playback, volume, night, browsing and favorites, with their states
└── ui/
    ├── extensions/     # Translations of errors, countries and BuildContext
    ├── screens/        # Splash, home, player and night
    └── widgets/
        ├── common/     # Shared by several screens
        ├── home/       # Search, filters, station list and mini player
        ├── library/    # Favorites and recently played
        ├── night/      # Scene, weather, creatures and mixes of the night screen
        ├── player/     # Parts of the full screen player
        └── splash/     # Loading screen
```

---

## 🚀 How to Run the Application

### 📋 Prerequisites
*   **Flutter SDK** (`>= 3.47.0`) - [Install Flutter](https://docs.flutter.dev/get-started/install)
*   **Android Studio & SDK** for Android builds
*   **Xcode** and **CocoaPods** for iOS builds

### 📥 Run Commands

```bash
git clone https://github.com/vicajilau/flutter-radio-tuner.git
cd flutter-radio-tuner
flutter pub get
dart run build_runner build
flutter run
```

To check your changes:

```bash
dart format .
flutter analyze
flutter test
```

CI runs the same three, and builds the Android app. The analyzer is set to its strict modes, and `dynamic` is not used: values of unknown type, such as decoded JSON, are `Object?` and checked before use.

Tests replace the platform plugins with the fakes in `test/support/`, so they need no device.

The Riverpod code (`*.g.dart`) is not committed. Run `build_runner` again after changing a `@riverpod` provider, and `gen-l10n` after changing the translations:

```bash
dart run build_runner build
flutter gen-l10n
```

### 🔐 Signing Android Releases

Release builds are signed with your own key. Without it they fall back to the debug keys, which stores reject.

1.  **Create the keystore** outside the repository, and keep a backup of it and its passwords:
    ```bash
    keytool -genkeypair -v -keystore ~/las-fuesas-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
    ```

2.  **Create `android/key.properties`** (ignored by git):
    ```properties
    storeFile=/absolute/path/to/las-fuesas-upload.jks
    storePassword=your-store-password
    keyAlias=upload
    keyPassword=your-key-password
    ```

3.  **Build the bundle** to upload to Google Play:
    ```bash
    flutter build appbundle
    ```

---

## 🌙 Night Sounds

The recordings are from [Freesound](https://freesound.org), all under [Creative Commons 0](https://creativecommons.org/publicdomain/zero/1.0/). They were looped and levelled for the app.

| Sound | Recording | Author |
| --- | --- | --- |
| Rain | [416227](https://freesound.org/s/416227/) | rasunter255 |
| Thunder | [717845](https://freesound.org/s/717845/) | TRP |
| Campfire | [729396](https://freesound.org/s/729396/) | HECKFRICKER |
| Stream | [637977](https://freesound.org/s/637977/) | kyles |
| Wind | [459981](https://freesound.org/s/459981/) | florianreichelt |
| Frogs | [687212](https://freesound.org/s/687212/) | Traviow |
| Crickets | [522299](https://freesound.org/s/522299/) | Defelozedd94 |
| Owls | [101345](https://freesound.org/s/101345/) | raoul_slayer |

## 📄 License

This project is licensed under the **GNU General Public License v3.0 (GPL-3.0)**.


