# Flutter mobile companion — Stage 2

Reserved for the Android/iOS application. It will be a purpose-built touch-first workspace, not a scaled desktop overlay. It consumes shared JSON contracts and uses local SQLite caching with revision-aware synchronization.

Android overlay features require user-granted permissions and visible foreground-service behavior where applicable. iOS has no unrestricted system-wide overlay; use supported widgets, share extensions, notifications and multitasking. Background work remains OS-managed.
