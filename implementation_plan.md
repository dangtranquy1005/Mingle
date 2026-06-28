# Configure Firebase App Check

This plan details the changes to configure and initialize Firebase App Check for both Android (emulator/production) and iOS.

## User Review Required

> [!IMPORTANT]
> - We will add the `firebase_app_check` dependency to `pubspec.yaml`.
> - We will initialize App Check in `lib/main.dart` right after `Firebase.initializeApp()`.
> - For local development (debug mode), we use `AndroidProvider.debug` and `AppleProvider.debug`. When running the app, a debug token will be printed in the debug console/Logcat. You must register this debug token in your Firebase Console under **App Check -> Apps -> Manage debug tokens** for Firebase services (like Firestore) to authorize requests from the emulator/device.

## Proposed Changes

### Configuration Files

#### [MODIFY] [pubspec.yaml](file:///d:/Download2/Instagay/pubspec.yaml)
- Add `firebase_app_check` dependency:
  ```yaml
  firebase_app_check: ^0.3.0
  ```

### Main Application File

#### [MODIFY] [main.dart](file:///d:/Download2/Instagay/lib/main.dart)
- Import `package:firebase_app_check/firebase_app_check.dart`.
- Import `package:flutter/foundation.dart` (for `kDebugMode`).
- Call `await FirebaseAppCheck.instance.activate(...)` with dynamic providers:
  - `androidProvider`: Use `AndroidProvider.debug` in debug mode, and `AndroidProvider.playIntegrity` in release mode.
  - `appleProvider`: Use `AppleProvider.debug` in debug mode, and `AppleProvider.deviceCheck` in release mode.

## Verification Plan

### Automated Tests
- Run `flutter pub get` to download the package.
- Run `flutter analyze` to ensure no syntax/compilation errors.

### Manual Verification
- Run the app on the emulator.
- Observe the console logs for the App Check debug token (e.g., `Enter this debug token into the Firebase Console: ...`).
- Verify that the App Check warning (`No AppCheckProvider installed`) is resolved and requests to Firebase succeed.
