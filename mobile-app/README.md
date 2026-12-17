# Flutter mobile companion — Stage 2

A touch-first mobile workspace for Android and iOS. It is not a compressed desktop overlay.

## Prerequisites
- Flutter stable SDK (Dart 3.5 or later as declared in pubspec).
- Android Studio/Android SDK for Android builds.
- Xcode and a macOS host for iOS builds and signing.

## Generate native runner projects

The checked-in Dart source and pubspec generate native runner folders. From \`mobile-app/\` run:

\`\`\`sh
flutter create --platforms=android,ios --project-name studio_lite_mobile --org com.studiolitehelper .
flutter pub get
flutter analyze
flutter test
flutter run
\`\`\`

iOS builds/signing must be performed on macOS with Xcode. Android APK/AAB packaging is performed with Android SDK.

## Implemented mobile features
- Phone bottom navigation and tablet navigation rail.
- Home dashboard and desktop connection health.
- DataModel snapshot search and hierarchy inspection.
- AI collaboration status view (manual handoff is explicitly shown; native automation belongs to Stage 5).
- Change review queue with approve/reject actions.
- Manual pairing dialog using desktop LAN IP, one-time pairing code and SHA-256 TLS fingerprint.
- Secure token persistence via platform secure storage.
- SQLite cache for last synchronized Studio status and hierarchy snapshot.
- Offline read-only display; privileged approval actions are disabled while offline.

## Pairing
1. Start desktop helper on the same trusted Wi-Fi/LAN.
2. On desktop, open Settings and enable LAN companion. This is opt-in.
3. Copy the desktop IPv4 address, port 43822, pairing code and SHA-256 certificate fingerprint.
4. On mobile choose More → Pair desktop and enter the displayed values exactly.
5. Verify the fingerprint. The client pins that certificate and uses HTTPS.
6. Mobile stores its bearer token in secure storage and cached project state in SQLite.

A desktop restart or disabling LAN companion revokes the active mobile pairing session. The mobile More → Disconnect action also attempts authenticated self-revocation before clearing local credentials. If the phone is offline, the server grant remains until LAN is disabled or the desktop restarts. Pair again to continue. Do not expose the LAN port to the public internet.

## OS behavior
- Android system overlay is not enabled by default in Stage 2. A future opt-in overlay must request Android overlay permission and use a user-visible foreground service where required.
- iOS/iPadOS do not support an unrestricted system-wide floating overlay. Use supported in-app multitasking, share extensions, widgets and notifications.
- Background synchronization is limited by both mobile operating systems. Cached state remains available when the app is offline.
- Heavy 3D processing is not part of Stage 2; mobile is for project inspection and approvals.
