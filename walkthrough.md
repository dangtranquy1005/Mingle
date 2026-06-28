# Walkthrough - Rename Application to Mingle

The application has been successfully renamed from "Instagray" / "Instagay" to **Mingle** across all user-facing screens, components, notifications, and the Android display label.

---

## 1. User-Facing Renaming
- **App Launcher (Android)**: Renamed display label in `AndroidManifest.xml` from `'instagay'` to `'Mingle'`.
- **Global Config (`lib/main.dart`)**: Renamed title of `MaterialApp` to `'Mingle'`.
- **Feed Screen (`feed_screen.dart`)**:
  - AppBar title logo updated from `'Instagray'` to `'Mingle'`.
  - Welcome banner message updated to `'Chào mừng đến với Mingle'`.
- **Login Screen (`login_screen.dart`)**:
  - Main logo text updated from `'Instagay'` to `'Mingle'`.
- **Register Screen (`register_screen.dart`)**:
  - Main logo text updated from `'Instagay'` to `'Mingle'`.
- **Notifications (`notification_service.dart`)**:
  - Notification channel ID renamed to `'mingle_channel_id'`.
  - Channel name updated to `'Mingle Notifications'`.
  - Channel description updated to `'Channel for Mingle notifications'`.

---

## 2. Technical Stability Details
- Internal package namespace and application ID are left as `com.example.instagay`. This ensures that the integration with Firebase Services, Google Services Client credentials, App Check debug tokens, and other environment setups remain fully active and do not break.

---

## 3. Next Steps for Verification
1. Run dependencies download:
   ```bash
   flutter pub get
   ```
2. Build and launch:
   ```bash
   flutter run
   ```
3. Analyze code health:
   ```bash
   flutter analyze
   ```
