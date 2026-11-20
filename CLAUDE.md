# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Common Commands

```bash
flutter pub get          # Install dependencies
flutter run              # Run on connected device/emulator
flutter build apk        # Build Android APK
flutter build ios        # Build iOS app
flutter analyze          # Static analysis
flutter test             # Run tests (test/ directory is currently empty)
```

## Architecture Overview

This is a Flutter app called **Tese** — a dual-role video/music streaming and content creation platform with integrated payments. The package name is `smacredit`.

### Two User Roles

- **Client (consumer)**: code lives in `lib/client/` — browse channels, watch/listen to content, follow creators, manage library, view live events
- **Content Creator**: code lives in `lib/src/content-creator/` — manage channels/playlists, upload videos, track analytics, receive payouts

Auth, profile, payments (payout side), and shared infrastructure live under `lib/src/`.

### State Management

Uses `mvc_pattern` with `ValueNotifier` for reactive state. All controllers extend `ControllerMVC`.

Global notifiers in `lib/src/repositories/settings_repository.dart`:
- `setting` — app config loaded from `assets/cfg/app_settings.json`
- `themeNotifier` — dark/light mode
- `uploadProgressMap` — ongoing file upload progress
- `navigatorKey` / `routeObserver` — global navigator

User state in `lib/src/repositories/user_repository.dart`:
- `currentuser` — logged-in `UserModel` (contains JWT token and `User` object)
- `cloudFrontCookieNotifier` — CDN cookie state

### Routing

All ~60 named routes are defined in `lib/src/Route_generator.dart` using `CupertinoPageRoute`. Navigation passes data via `RouteSettings.arguments`. The `routeObserver` from `settings_repository.dart` controls mini-player visibility (it hides when the full player route is active).

### App Initialization Order (`lib/main.dart`)

The startup sequence matters — services must initialize in order:
1. `FlutterDownloader.initialize()` → background downloads
2. `AudioService.init(MyAudioHandler)` → background audio
3. `GlobalConfiguration().loadFromAsset("app_settings")` → API URLs
4. `Firebase.initializeApp()` → Firebase
5. `initSettings()` → app settings
6. `LoadUser()` → restore session from SharedPreferences
7. `TeseUploadManager.instance.loadHistory()` → resume interrupted uploads
8. `FileDownloader().trackTasks().resumeFromBackground()` → resume downloads

### Authentication Flow

1. Splash → email → OTP → KYC (ID document scan via ML Kit + liveness detection) → JWT issued
2. JWT stored in `SharedPreferences` via `TokenService` (`lib/src/auth/controller/shared_preferences_helper.dart`)
3. HTTP interceptor (`lib/src/auth/repository/inteceptor.dart`) extends `RetryClient` — auto-renews JWT on 401 by calling `/auth/renew-token`, updates `currentuser`, and retries the original request
4. `RetryClient` wraps `http.Client` with up to 8 retry attempts for network failures

### API Layer

- Base URL from `assets/cfg/app_settings.json`: `api_base_url` (production) or `server_api_base_url` (staging)
- Edit `app_settings.json` to switch environments — no build flavors exist
  - Production: `https://api.tese.africa/api`
  - Staging: `http://178.63.147.134:8005/api`
  - Storage base URL is a separate key (`base_url`)
- `http` package + `RetryClient` for standard requests
- `dio` for multipart file uploads (videos, images)
- CloudFront signed cookies for `media.tese.africa` CDN, managed by `CloudFrontCookieNotifier` (`lib/client/models/cookie_manager.dart`) — auto-refreshes before expiry; iOS requires a MethodChannel bridge (`com.tese/cookies`)

### Audio/Video Players

- `MyAudioHandler` (extends `BaseAudioHandler`) in `lib/client/players/audio_handler.dart` — background audio playback
- `GlobalAudioProgressBar` mini-player overlays all screens except the full player screen
- Video: `chewie` + `video_player`; Live streaming: `ant_media_flutter`
- `TeseUploadManager` singleton (`lib/src/content-creator/controller/upload_manager.dart`) — tracks all in-progress creator uploads, survives app restarts via `loadHistory()`

### Data Persistence

- `SharedPreferences` — user session, tokens, theme preference
- `sqflite` — offline download tracking (`lib/client/downloads/downloaddb.dart`)
- `flutter_secure_storage` — sensitive data
- Firebase Firestore — cloud data (live events, comments)

### Theming

- Dark/light via `themeNotifier`; brand green `#00D285`, brand red `#FF4B2B`
- Custom fonts: Poppins, FigTree (in `assets/fonts1/`)
- Responsive layout uses `flutter_screenutil` with design base `390×844`

### Key Third-Party Integrations

- **Payments**: `smat_pay_payment_plugin` (local package, `packages/`) — handles Visa/Mastercard and EcoCash
- **Firebase**: Auth, Firestore, Cloud Messaging (project: `tese-eba00`)
- **ML Kit**: `google_mlkit_text_recognition` for ID/document OCR during KYC
- **Liveness detection**: `flutter_liveness_detection_randomized_plugin`
- **Live streaming**: `ant_media_flutter`

### Adding a New Feature

**Creator feature**: create `lib/src/<feature>/` with `models/`, `controller/` (extending `ControllerMVC`), `repository/`, and `widgets/` subdirectories, then register routes in `Route_generator.dart`.

**Client feature**: same structure under `lib/client/<feature>/`.

**File upload**: use `dio` multipart in the repository, track progress via `uploadProgressMap` notifier, integrate with `TeseUploadManager` for resume support.
