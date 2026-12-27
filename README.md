# Pairly Flutter app

Pairly is an Android dating demo. Create a profile, swipe right to accept or left to skip, and see mutual matches update live through Firestore.

## Run locally

1. Install Flutter with Dart 3.12.2 or a compatible newer Dart 3 release, the Android SDK and JDK 17. Check the setup with `flutter doctor`.
2. Start the [Pairly backend](../backend/README.md). Use the same Firebase project for the Android app `com.pairly.pairly`. Place its client configuration at `android/app/google-services.json`.
3. Start an Android emulator. From the `mobile` folder, run the following commands.

```powershell
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5000
```

For a physical phone, connect it to the same trusted network as the computer and replace `10.0.2.2` with the computer's LAN IP. Use the address configured for the backend.

To test a mutual match, sign in with two test accounts and have each accept the other. Imported fictional profiles cannot swipe back.

[Full project guide](../README.md)
