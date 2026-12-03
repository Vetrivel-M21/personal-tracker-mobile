# Aura Mobile App (Flutter)

Aura Fitness Challenge & Personal Tracker mobile client built with Flutter, Riverpod, and Dio.

## Development & Networking

By default, the app points to `https://api.aura.app` in production. For local development, cleartext traffic is permitted via the debug network security configuration (`android/app/src/debug/res/xml/network_security_config.xml`).

### Running Locally

To run the app pointing to your local development backend:

#### Android Emulator (pointing to host machine):
```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

#### Physical Device (LAN IP of host machine):
```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.100:8080
```

#### Windows / Web / Desktop:
```bash
flutter run -d windows --dart-define=API_BASE_URL=http://localhost:8080
```

## Release Signing Configuration

The Android build configuration supports custom release signing via `android/key.properties`. This file is git-ignored and should not be checked into version control.

To configure release signing:
1. Generate your release keystore:
   ```bash
   keytool -genkey -v -keystore android/app/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. Create `android/key.properties` with the following content:
   ```properties
   storePassword=your_store_password
   keyPassword=your_key_password
   keyAlias=upload
   storeFile=../app/upload-keystore.jks
   ```
3. Build the release APK or app bundle:
   ```bash
   flutter build apk --release
   # or
   flutter build appbundle --release
   ```

If `android/key.properties` is missing, the release build automatically falls back to debug signing to facilitate local release testing.

## How to Enable Arena

> **Store Hygiene Note:** While `FEATURE_COMPETITION` is off, do **not** mention leaderboards or AI camera rep counting in the Google Play Store listing, release notes, or store screenshots.

To enable Arena (push-up/pull-up challenges, regional leaderboards, and AI camera counter):

1. **Complete the Launch Checklist:** Review and sign off every item in [docs/ARENA_LAUNCH_CHECKLIST.md](docs/ARENA_LAUNCH_CHECKLIST.md).
2. **Restore Android Camera Permissions:** Uncomment the `CAMERA` permission and `uses-feature` lines in `android/app/src/main/AndroidManifest.xml` (and remove any `tools:node="remove"` override if present).
3. **Update Privacy Policy & Data Safety:** Update your published privacy policy and Play Console Data safety form to declare camera (on-device pose detection) and optional location usage.
4. **Enable the Server Flag:** Set `FEATURE_COMPETITION=true` in `personal-tracker-API`'s environment and restart the API server (for local debug testing, you can also pass `--dart-define=FEATURE_COMPETITION=true`).

## Health Apps Declaration Worksheet (Google Play)

- **App Category / Health Features:** Activity and fitness; optional weight tracking (`weight_kg` / `height_cm` in `user_profiles`, strictly optional and skippable).
- **Data Safety Draft:** See [docs/PRIVACY_AND_DATA_SAFETY.md](docs/PRIVACY_AND_DATA_SAFETY.md) for field-by-field purpose, retention, export (`GET /api/me/export`), and deletion (`DELETE /api/me`).
- **Consent Gate:** Health categories (`health_flags`) are rejected by the server until explicit consent (`POST /api/me/consent`) is recorded.
- **Medical Disclaimer (required in store listing, onboarding, and plan screens):**
  > Not medical advice. Consult a professional before starting an exercise program.
