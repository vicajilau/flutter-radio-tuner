<p align="center">
  <img src=".github/assets/app_icon.png" width="140" alt="Las Fuesas logo" />
</p>

<h1 align="center">Las Fuesas</h1>

<p align="center">
  Radio stations from all over the world, and the sounds of a night in the countryside to fall asleep to.
</p>

<p align="center">
  <a href="https://github.com/vicajilau/flutter-radio-tuner/actions/workflows/ci.yml">
    <img src="https://github.com/vicajilau/flutter-radio-tuner/actions/workflows/ci.yml/badge.svg?branch=main" alt="Flutter CI" />
  </a>
  <a href="https://github.com/vicajilau/flutter-radio-tuner/actions/workflows/release.yml">
    <img src="https://github.com/vicajilau/flutter-radio-tuner/actions/workflows/release.yml/badge.svg" alt="Release" />
  </a>
  <a href="https://github.com/vicajilau/flutter-radio-tuner/actions/workflows/pages.yml">
    <img src="https://github.com/vicajilau/flutter-radio-tuner/actions/workflows/pages.yml/badge.svg" alt="Website" />
  </a>
</p>

<p align="center">
  <a href="https://github.com/vicajilau/flutter-radio-tuner/releases/latest">
    <img src="https://img.shields.io/github/v/release/vicajilau/flutter-radio-tuner?label=version" alt="Latest release" />
  </a>
  <a href="LICENSE">
    <img src="https://img.shields.io/github/license/vicajilau/flutter-radio-tuner" alt="License" />
  </a>
  <a href="https://vicajilau.github.io/flutter-radio-tuner/">
    <img src="https://img.shields.io/badge/website-online-2ea44f" alt="Website of the app" />
  </a>
  <a href="https://vicajilau.github.io/flutter-radio-tuner/privacy.html">
    <img src="https://img.shields.io/badge/privacy-no%20ads%20or%20accounts-blue" alt="Privacy policy" />
  </a>
</p>

<p align="center">
  <img src=".github/assets/screenshots/home_day.jpg" width="24%" alt="Home screen by day, with a frog singing" />
  <img src=".github/assets/screenshots/home_night.jpg" width="24%" alt="Home screen by night, with the crickets asleep" />
  <img src=".github/assets/screenshots/player.jpg" width="24%" alt="Player screen" />
  <img src=".github/assets/screenshots/night_sounds.jpg" width="24%" alt="Night screen with rain, campfire, frogs, crickets and owls" />
</p>

A free app without ads, written in Flutter. It runs on Android; the iOS project is in place, but it has never been built or tried.

---

## 📲 Install

Download the APK from the [latest release](https://github.com/vicajilau/flutter-radio-tuner/releases/latest). To get updates on their own, add `https://vicajilau.github.io/flutter-radio-tuner/fdroid/repo` as a repository in F-Droid (or Droid-ify), or follow the releases with [Obtainium](https://github.com/ImranR98/Obtainium).

---

## 📻 Radio

*   Popular stations, search by name, and filters by genre and country, from the community-driven [Radio Browser](https://www.radio-browser.info) directory.
*   Favorites you can drag into your order, and the stations played recently.
*   Plays in the background, with controls in the notification and on the lock screen.
*   Shows the current song, when the station sends it.
*   A sleep timer that fades the volume out.
*   Gets back on its own after the network drops or a stream fails.

## 🌙 Night

Tap the landscape at the top of the home screen.

*   Rain, thunder, campfire, stream, wind, frogs, crickets and owls, in any combination.
*   The landscape is the control: touch the fire, the river or the owls to turn their sound on and off.
*   A volume for each sound.
*   Save your mixes, with their volumes and timer, and name them if you like.
*   The moon sets the timer, and everything fades out when it ends.
*   The radio stays silent meanwhile, and comes back when you leave.

## 🐸 And also

*   Illustrated by day in the light theme and by night in the dark one.
*   Frogs by day and crickets by night that sing while the radio plays, and sleep while it does not.
*   English and Spanish.

---

## 🛠 Development

You need the **Flutter SDK** (`>= 3.47.0`, [install it](https://docs.flutter.dev/get-started/install)) and the **Android SDK**; for iOS, **Xcode** and **CocoaPods**.

### Run it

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

### Signing Android releases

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

### Publishing a release

Pushing a tag such as `v1.0.0`, equal to the version in `pubspec.yaml`, builds the signed APK, publishes it in a GitHub release and rebuilds the F-Droid repository on GitHub Pages. The notes come from `fastlane/metadata/android/en-US/changelogs/<build number>.txt`.

The workflow needs four repository secrets: `ANDROID_KEYSTORE_BASE64` (the keystore in base64), `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` and `ANDROID_KEY_PASSWORD`.

### Architecture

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

### Stations data

The app asks `https://all.api.radio-browser.info/json/servers` for the available mirrors and picks one at random, moving to the next one if a request fails. If the list cannot be fetched, it uses a built-in set. Popular stations, genres and countries are cached on the device, so the last results show up right away, and an old copy is used when no mirror answers.

### Dependency overrides

Two plugins are temporarily taken from a fork, until these fixes are released:

*   [`flutter_volume_controller`](https://github.com/vicajilau/flutter_volume_controller): [built-in Kotlin](https://github.com/yosemiteyss/flutter_volume_controller/pull/107).
*   [`audio_service`](https://github.com/vicajilau/audio_service): [notification icons in release builds](https://github.com/ryanheise/audio_service/pull/1167) and [notification left behind after stopping](https://github.com/ryanheise/audio_service/pull/1168).

---

## 🎧 Sound Credits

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

*   **Code:** [GNU General Public License v3.0](LICENSE).
*   **Illustrations and app icon:** [Creative Commons Attribution-ShareAlike 4.0](https://creativecommons.org/licenses/by-sa/4.0/).
*   **Sounds:** Creative Commons 0, see the credits above.
*   **Fonts:** Fredoka and Nunito, under the [SIL Open Font License](https://openfontlicense.org).
