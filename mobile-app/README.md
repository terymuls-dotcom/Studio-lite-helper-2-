# Studio Lite Helper — Android and iOS app (Stage 2)

**This is the primary product.** The supported end-user application targets Android phones/tablets and iPhone/iPad. It is not a companion-only viewer and it is not a scaled desktop overlay.

## Product rules

- The app launches and provides local project functionality without a desktop computer.
- Core mobile navigation, project metadata, local drafts, script editing/review surfaces, cached assets, activity and preferences remain usable offline.
- Desktop connectivity is optional. It exists only to relay operations that require Roblox Studio running on Windows/macOS through the authorized Studio plugin.
- No mobile UI may claim to directly run Roblox Studio, install a Studio plugin, or mutate a live Studio DataModel without the desktop bridge.
- Android and iOS have distinct permission/background behavior; do not pretend their capabilities are identical.

## Prerequisites

- Flutter stable SDK (Dart 3.5 or later as declared in pubspec).
- Android Studio/Android SDK for Android builds.
- Xcode and a macOS host for iOS builds and signing.

## Generate native runner projects

From `mobile-app/`:

```sh
flutter create --platforms=android,ios --project-name studio_lite_mobile --org com.studiolitehelper .
flutter pub get
flutter analyze
flutter test
flutter run
```

iOS builds/signing require macOS with Xcode. Android APK/AAB packaging uses the Android SDK.

## Stage 2 mobile workspace

- Phone bottom navigation and tablet navigation rail.
- Mobile-first home dashboard and project switcher.
- Local SQLite project/cache persistence.
- DataModel snapshot search and hierarchy inspection when an optional desktop Studio bridge is connected.
- Manual AI handoff status; native app automation remains Stage 5.
- Change review queue with approve/reject actions when paired to the authorized bridge.
- Secure pairing credentials in platform secure storage.
- Offline read-only cached Studio state and offline-first local project metadata/drafts.
- Connection state and explicit stale-data indicators.

## Optional desktop Roblox Studio integration

1. Start the optional desktop bridge on the same trusted Wi-Fi/LAN as the phone.
2. On desktop, explicitly enable the LAN companion listener.
3. Obtain the desktop IPv4 address, port 43822, one-time pairing code and SHA-256 certificate fingerprint.
4. On mobile choose More → Pair desktop and enter the values exactly.
5. Verify the fingerprint. The client pins the certificate and uses HTTPS.
6. Mobile stores its bearer token in platform secure storage.

A desktop restart or disabling LAN companion revokes active grants. The mobile Disconnect action attempts authenticated self-revocation. If the phone is offline, the server grant remains until LAN is disabled or the desktop restarts. Do not expose the LAN port to the public internet.

## OS behavior

- Android system overlays are not enabled by default. Any future floating assistant must request relevant overlay permission and use a user-visible foreground service where required.
- iOS/iPadOS do not permit unrestricted system-wide floating overlays. Use supported in-app multitasking, share extensions, widgets and notifications.
- Background synchronization is OS-managed and limited.
- Heavy mesh processing and live Roblox Studio mutation are delegated to the optional desktop integration where available; the mobile app still provides local project work and lightweight previews.
