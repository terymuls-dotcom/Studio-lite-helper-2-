# Native AI adapters — Stage 5

Reserved for adapters to user-installed Gemini, Claude and ChatGPT clients. Developer API keys are prohibited. Use supported OS accessibility, clipboard, file, share-sheet and deep-link handoffs only. Never bypass authentication or application protections. Where response verification is unavailable, require manual confirmation.

## OpenAI generation provider

OpenAI is the selected provider for built-in AI features such as Luau generation, explanation, debugging, refactoring and GUI generation. Mobile clients must call an authenticated application backend; the OpenAI API key is stored only as a server-side environment secret and must never be shipped in Flutter assets, source code, app preferences or the APK/IPA.

The backend must enforce request limits, validate input sizes, avoid logging secrets, and return generated code as an untrusted proposal. The app displays the response for review and requires the user to copy or explicitly accept it; AI output is never silently injected into Studio Lite. The OpenAI API integration is not considered live until a backend endpoint, server-side key configuration and end-to-end tests are present.

## Overlay behavior

- Android: request the system "Display over other apps" permission only after the user enables the floating assistant. Provide a visible draggable bubble and compact panel with a clear close/disable control. The overlay must not capture Roblox credentials or automate Roblox interactions.
- iOS: persistent system-wide floating overlays are not supported for ordinary apps. Use the in-app assistant and share-sheet/clipboard handoff instead.

