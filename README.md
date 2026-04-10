# Guildwell Flutter

Mobile client for the SparlingChain platform — mirrors the webclient portal for individual clients and company accounts.

---

## Table of Contents

- [Project Structure](#project-structure)
- [Prerequisites](#prerequisites)
- [Environment Variables](#environment-variables)
- [Connecting to a Simulation / Local Backend](#connecting-to-a-simulation--local-backend)
- [Running the App](#running-the-app)
- [Android Gradle & SDK](#android-gradle--sdk)
- [Code Generation](#code-generation)
- [Building for Production](#building-for-production)
  - [Android APK / AAB](#android-apk--aab)
  - [iOS IPA](#ios-ipa)
- [Architecture Overview](#architecture-overview)
- [API Contract Summary](#api-contract-summary)

---

## Project Structure

```
guildwell-flutter/
├── .env                        # Environment variables (see section below)
├── pubspec.yaml
├── analysis_options.yaml
│
├── lib/
│   ├── main.dart               # App entry point — loads .env, initialises Dio
│   ├── router.dart             # GoRouter routes + auth & permission guards
│   │
│   ├── config/
│   │   └── api_config.dart     # Base URL + all endpoint paths (reads from .env)
│   │
│   ├── services/
│   │   ├── api_client.dart     # Static Dio HTTP client — one method per endpoint
│   │   └── auth_storage.dart   # Secure token persistence (FlutterSecureStorage)
│   │
│   ├── providers/
│   │   ├── auth_provider.dart      # Login / 2FA / session-restore (Riverpod)
│   │   └── documents_provider.dart # Pending documents state
│   │
│   ├── models/
│   │   ├── auth_models.dart    # LoginResponse, AuthSession, TwoFactorSetupResponse
│   │   └── client_models.dart  # ClientProfile, CompanyProfile, PendingDocument, InboxMessage
│   │
│   ├── screens/
│   │   ├── login_screen.dart
│   │   ├── home_screen.dart
│   │   ├── account_screen.dart
│   │   ├── inbox_screen.dart
│   │   ├── transactions_screen.dart
│   │   ├── spot_trading_screen.dart
│   │   ├── kyc_screen.dart         # Sumsub KYC — embedded WebView
│   │   ├── documents_screen.dart
│   │   └── treasury/
│   │       ├── treasury_screen.dart
│   │       ├── balance_screen.dart
│   │       ├── history_screen.dart
│   │       ├── settlement_screen.dart
│   │       ├── opportunities_screen.dart
│   │       └── beneficiaries_screen.dart
│   │
│   ├── widgets/
│   │   ├── gw_button.dart
│   │   ├── gw_text_field.dart
│   │   ├── gw_card.dart
│   │   ├── error_banner.dart
│   │   └── status_badge.dart
│   │
│   ├── theme/
│   │   └── app_theme.dart      # Dark theme, Material 3, brand colours (platform system font)
│   │
│   └── utils/
│       ├── jwt_utils.dart      # JWT decode + expiry check (no external lib)
│       └── countries.dart
│
├── assets/
│   └── images/                 # Optional image assets (see pubspec.yaml)
│
├── android/
│   ├── settings.gradle           # Declarative Flutter + AGP + Kotlin plugins
│   ├── build.gradle              # Repository config (no legacy buildscript)
│   ├── gradle/wrapper/           # Gradle wrapper (see [Android Gradle & SDK](#android-gradle--sdk))
│   └── app/
│       ├── build.gradle          # compileSdk 36, targetSdk 35, Flutter Gradle plugin
│       ├── proguard-rules.pro    # Used when minifyEnabled is true (release)
│       └── src/main/res/
│           └── mipmap-*/         # Launcher icons (ic_launcher, ic_launcher_round)
│
└── ios/
    └── Runner/
        └── Info.plist          # Camera, FaceID, PhotoLibrary permissions
```

---

## Prerequisites

| Tool | Version |
|------|---------|
| Flutter SDK | ≥ 3.3.0 |
| Dart SDK | ≥ 3.3.0 (bundled with Flutter) |
| Android Studio / SDK | for Android builds (`compileSdk` 36, `targetSdk` 35; install API 36 platform if prompted) |
| Xcode | ≥ 15, for iOS builds |
| CocoaPods | required for iOS (`sudo gem install cocoapods`) |

Check your setup:

```bash
flutter doctor
```

---

## Environment Variables

The app reads configuration from a `.env` file at the project root. This file is bundled as a Flutter asset at build time.

Create `.env` at the repo root and set the variables below. Add `.env` to `.gitignore` if you do not want secrets in version control. The app only loads the asset named **`.env`** (see `pubspec.yaml`); a backup copy can live in e.g. `.env.backup` on disk, but the build still bundles `.env`.

`.env` fields:

| Variable | Required | Description | Default (if missing) |
|----------|----------|-------------|----------------------|
| `API_BASE_URL` | Yes | Base URL of the SparlingChain REST API | `http://localhost:8000/api/v1` |
| `SUMSUB_IFRAME_URL` | No | Sumsub KYC service root URL | `https://api.sumsub.com` |

Examples:

```dotenv
# Physical device on same Wi‑Fi as your computer (replace with your machine’s IP)
API_BASE_URL=http://192.168.1.42:8000/api/v1

# Android emulator — backend on the host Mac/PC (NOT localhost; see below)
API_BASE_URL=http://10.0.2.2:8000/api/v1

SUMSUB_IFRAME_URL=https://api.sumsub.com
```

> **Note:** The `.env` file must stay named `.env` because `pubspec.yaml` declares it as an asset under that exact name.

> **Android emulator:** `http://localhost:8000` points at the **emulator**, not your computer. Use **`http://10.0.2.2:<port>/api/v1`** so the app reaches SparlingChain running on the host.

---

## Connecting to a Simulation / Local Backend

The app's entire network layer lives in `lib/services/api_client.dart` and reads its base URL from `API_BASE_URL` in `.env`.

### Steps

1. **Start your backend / mock server** on a reachable host and port.

2. **Update `.env`:**
   ```dotenv
   API_BASE_URL=http://<host>:<port>/api/v1
   ```
   - **Android emulator → host machine:** `http://10.0.2.2:8000/api/v1` (not `localhost`)
   - **iOS Simulator → host machine:** `http://127.0.0.1:8000/api/v1` or `http://localhost:8000/api/v1` usually works
   - **Physical device (Wi‑Fi):** your computer’s LAN IP, e.g. `http://192.168.1.42:8000/api/v1`
   - **Staging / production:** full HTTPS base URL including `/api/v1` if that is how the API is mounted

3. **Run the app** (full **restart** after `.env` changes — hot reload does not reload assets):
   ```bash
   flutter run
   ```

### What the Backend Must Implement

The app expects a JSON REST API with Bearer token auth. Key endpoint groups (all prefixed by `API_BASE_URL`):

| Group | Paths |
|-------|-------|
| Auth | `POST /auth/login`, `POST /auth/2fa/verify`, `/auth/password-reset/*` |
| Client profile | `GET/PATCH /clients/me`, `/clients/me/password` |
| Company profile | `GET/PATCH /companies/me`, `/companies/me/users` |
| 2FA | `/clients/me/2fa/{status,setup,enable,disable}` (and `/companies/me/…` variants) |
| KYC | `POST /kyc/applicant`, `GET /kyc/token`, `GET /kyc/status` (and `company-kyc` variants) |
| Documents | `GET /clients/me/documents/pending`, `POST /clients/me/documents/:id/accept` |
| Treasury | `/client-bank-accounts/me`, `/client-wallets/me`, `/beneficiaries/me`, `/opportunities/me` |
| Trading | `/trading/markets`, `/trading/account`, `/trading/rfq`, `/trading/execute` |
| Portfolio | `/transaction-checks/summary`, `/transaction-checks/history` |
| Payments | `POST /payments/send` |
| Inbox | `GET /notifications/inbox`, `GET /notifications/inbox/unread-count` |

**Token shape** — the app decodes the JWT locally, so your tokens must include these claims:

```json
{
  "auth_type": "client",   // "client" or "company"
  "user_type": "viewer",   // UBO | Director | Executor | accountant | viewer (company only)
  "exp": 1720000000
}
```

**Login response shape** (minimal):

```json
{
  "access_token": "<jwt>",
  "expires_at": "2024-07-01T00:00:00Z",
  "requires_2fa": false
}
```

If `requires_2fa` is `true`, return a `temp_token` instead of `access_token`; the app will redirect to the TOTP entry screen and call `/auth/2fa/verify` with it.

---

## Running the App

```bash
# Install dependencies
flutter pub get

# Run on a connected device or emulator
flutter run

# Run on a specific device
flutter devices          # list available devices (use the id in the second column)
flutter run -d <device-id>

# Run in release mode (no debug overhead)
flutter run --release
```

### Android emulators

List AVDs and launch one (example id `Pixel_8`):

```bash
flutter emulators
flutter emulators --launch Pixel_8
```

`flutter run -d Pixel_8` is **not** reliable: Flutter expects the **device id** from `flutter devices` (e.g. `emulator-5554`), not necessarily the AVD name. After the emulator boots:

```bash
flutter devices
flutter run -d emulator-5554
```

**Logs:** errors and stack traces usually appear in the same terminal as `flutter run`. You can also run `flutter logs` or `adb logcat` (optionally filtered by your package / `flutter`).

---

## Android Gradle & SDK

The Android side follows Flutter’s **declarative Gradle plugin** layout (see [Flutter: applying Gradle plugins](https://docs.flutter.dev/release/breaking-changes/flutter-gradle-plugin-apply)):

| File | Role |
|------|------|
| `android/settings.gradle` | `pluginManagement` + `includeBuild` for Flutter’s Gradle tooling; `plugins` for `dev.flutter.flutter-plugin-loader`, Android Gradle Plugin, Kotlin |
| `android/build.gradle` | Shared repositories; no legacy `buildscript` classpath block |
| `android/app/build.gradle` | `plugins { com.android.application, org.jetbrains.kotlin.android, dev.flutter.flutter-gradle-plugin }`; `compileSdk` / `ndkVersion` / `targetSdk` |

Current **app** module settings (check `android/app/build.gradle` for exact values):

- **`compileSdk`:** 36 (required by current plugin set, e.g. WebView / shared_preferences Android implementations)
- **`targetSdkVersion`:** 35
- **`ndkVersion`:** `28.2.13676358` (aligned with JNI-related plugins)
- **`minSdkVersion`:** `flutter.minSdkVersion` from the Flutter SDK
- **Release:** `minifyEnabled true` with `proguard-rules.pro`

Flutter may warn that **Gradle**, **AGP**, or **Kotlin** versions should be raised further; when you upgrade Flutter, consider bumping the versions in `android/settings.gradle` and `android/gradle/wrapper/gradle-wrapper.properties` to match `flutter doctor` / `flutter build` suggestions.

---

## Code Generation

The project uses `riverpod_generator` for provider boilerplate. Run after adding or modifying annotated providers:

```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

For continuous generation during development:

```bash
flutter pub run build_runner watch --delete-conflicting-outputs
```

---

## Building for Production

### Android APK / AAB

**Debug APK** (for testing):

```bash
flutter build apk --debug
# Output: build/app/outputs/flutter-apk/app-debug.apk
```

**Release APK** (requires signing):

```bash
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

**Release AAB** (for Google Play):

```bash
flutter build appbundle --release
# Output: build/app/outputs/bundle/release/app-release.aab
```

**Signing setup** — create `android/key.properties` (not committed to git):

```properties
storePassword=<keystore-password>
keyPassword=<key-password>
keyAlias=<key-alias>
storeFile=<absolute-path-to-keystore.jks>
```

Then reference it in `android/app/build.gradle` under `signingConfigs`. See the [Flutter signing docs](https://docs.flutter.dev/deployment/android#signing-the-app) for the full setup.

---

### iOS IPA

> Requires macOS + Xcode ≥ 15 + an Apple Developer account.

**Build for a connected device** (ad-hoc / development):

```bash
flutter build ios --release
# Then archive and export via Xcode: open ios/Runner.xcworkspace
```

**Build an IPA via Xcode archive:**

1. Open `ios/Runner.xcworkspace` in Xcode.
2. Set your Team and Bundle ID (`com.guildwell.app`) under *Signing & Capabilities*.
3. Select *Any iOS Device* as the target.
4. Product → Archive.
5. In the Organizer, click *Distribute App* → choose method (App Store / Ad Hoc / Enterprise).

**Build IPA from command line** (requires export options plist):

```bash
flutter build ipa --release --export-options-plist=ios/ExportOptions.plist
# Output: build/ios/ipa/
```

**iOS permissions** — already declared in `Info.plist`:
- Camera — KYC identity verification
- FaceID — account security
- Photo Library — uploading identity documents

---

## Architecture Overview

| Layer | Technology |
|-------|-----------|
| State management | Riverpod (`StateNotifierProvider`) |
| Navigation | GoRouter with auth + permission guards |
| HTTP | Dio (15 s connect / 30 s receive timeout, Bearer auth) |
| Token storage | `flutter_secure_storage` (Keychain on iOS, EncryptedSharedPreferences on Android) |
| Environment config | `flutter_dotenv` — reads `.env` bundled as an asset |
| KYC | Sumsub via embedded `webview_flutter` |
| 2FA display | `qr_flutter` (TOTP QR code on setup) |
| Theme | Material 3, dark, platform system font, teal accent (`#16DBBE`) |

**Permission model** — decoded from the JWT `user_type` claim:

| Role | Treasury | Convert | See Balance |
|------|----------|---------|-------------|
| `client` (individual) | Yes | Yes | Yes |
| `viewer` | Yes | Yes | Yes |
| `accountant` | Yes | No | Yes |
| `Executor` | No | Yes | Yes |
| `Director` | No | No | No |
| `UBO` | No | No | No |
