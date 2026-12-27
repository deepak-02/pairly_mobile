# Pairly · Flutter Android app

Pairly lets fictional adults create a profile, discover people and see a match when both accept. Registration requires a date of birth and a minimum age of 18.

[Flutter repository](https://github.com/deepak-02/pairly_mobile) · [Backend repository](https://github.com/deepak-02/pairly_backend)

- **Android APK** [https://github.com/deepak-02/pairly_mobile/blob/main/apk/app-release.apk](https://github.com/deepak-02/pairly_mobile/blob/main/apk/app-release.apk)
- **Live API documentation** [http://129.225.74.146:5001/docs/](http://129.225.74.146:5001/docs/)
- **API base URL** `http://129.225.74.146:5001` · [Readiness check](http://129.225.74.146:5001/ready)

Sign in to GitHub with reviewer access to both private repositories. On the APK page, select **Download raw file** or use the [direct download](https://github.com/deepak-02/pairly_mobile/raw/refs/heads/main/apk/app-release.apk).

## Try the demo

Install the APK on two devices and sign in with separate test accounts. Share credentials privately. On device A, accept B and open **My Matches**. The list should stay unchanged until B accepts A. Both lists should then show one match without refreshing. Imported profiles cannot accept back.

## Run from source

Install Flutter with Dart 3.12.2 or a compatible newer Dart 3 version, the Android SDK and JDK 17. Start an emulator or connect an Android phone.

```sh
git clone https://github.com/deepak-02/pairly_mobile.git
cd pairly_mobile
flutter doctor
flutter pub get
flutter run
```

The app defaults to the live API. For a local [backend](https://github.com/deepak-02/pairly_backend#run-locally), use `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5000` on the Android emulator. On a phone, use the computer’s LAN address and configure the backend’s `HOST` and `APP_BASE_URL` accordingly.

Use the same Firebase project for the app and API. If switching projects, register `com.pairly.pairly` and replace `android/app/google-services.json`. For a fresh database, register two test accounts and at least five additional fictional adults through the app. Complete each profile.

Run `flutter analyze` and `flutter test`. Build with `flutter build apk --release`. The APK is written to `build/app/outputs/flutter-apk/app-release.apk`.

## Architecture decisions

- [Flutter BLoCs](lib/features/) manage screen state. Repositories handle API calls and local caching so widgets can be tested independently.
- Express validates decisions. A participant-only Firestore listener updates both match lists. [MatchesRepository](lib/features/matches/matches_repository.dart) merges live and REST results by match ID to prevent duplicates.

## Limitations

The assessment APK uses debug signing and an HTTP demo API. Use fictional data and disposable credentials. Offline browsing is limited to cached data. Decisions require a connection. Individual unmatching is reserved for the live round.

## AI tools used

Google Antigravity assisted with the initial implementation. OpenAI Codex assisted with refactoring, debugging, tests and documentation. The fictional profiles use AI-generated portraits.
