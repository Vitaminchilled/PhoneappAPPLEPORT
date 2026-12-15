# Blink for Apple (`PhoneappAPPLEPORT`) — Development Log

A chronological engineering log documenting the full native Apple (Swift / SwiftUI / CoreBluetooth) port of **Blink** from the Android codebase ([Vitaminchilled/Phoneapp](https://github.com/Vitaminchilled/Phoneapp)).

---

## `v2.2.0-apple` — Balanced Light Orange & Light Grey Colorway + Verified Artist Previews

### 1. Balanced Light Orange & Light Grey SwiftUI Palette
- Updated `BlinkColors`, `BlinkCardModifier`, `BlinkPrimaryButtonStyle`, `BlinkDashboardHeader`, and `BlinkHeroBanner` in `BlinkTheme.swift` to the airy light-grey (`#EFF1F4`, `#F5F6F8`, `#DDE1E8`, `#2B2F38`, `#69707D`) and warm light-orange (`#E68443`, `#EE9658`, `#F6B685`, `#FCE9DA`, `#B85E25`) colorway so orange accents and grey neutrals balance cleanly without overpowering one another.
- Updated `BlinkLogoMark`, `BlinkAuthWaveBackground`, and `BlinkDashboardBackdrop` in `BlinkArtwork.swift` to match Android's light-grey aurora backdrop, warm light-orange header wave, and soft apricot/silver radar rings & Blink beacon watermark.
- Updated `Assets.xcassets/AccentColor.colorset` (`#E68443`) and regenerated the 1024px `AppIcon.appiconset/AppIcon.png` in the slate-grey & light-orange brand gradient.

### 2. Corrected Artist Studio README Previews & Banner
- Replaced all 11 visual reference images in `docs/design-reference/` with the verified `v2.2.0` captures, fixing `06_artist_broadcast.png`, `07_artist_invites.png`, and `08_artist_analytics.png` so the Artist Studio section shows the actual Broadcast Composer, Invite Codes, and Subscriber Analytics dashboards instead of the Fan Hub.
- Updated `docs/assets/blink-apple-banner.svg` and `README.md` badges to match the new Light Orange & Light Grey visual identity.

---
## `v2.1.0-apple` — Ultra-Vibrant Electric-Blue Artwork, Full-Viewport Clipping & Spring/Haptic Motion

### 1. Ultra-Vibrant Electric-Blue & Neon-Cyan Visual Overhaul
- Upgraded `BlinkArtwork.swift` (`BlinkDashboardBackdrop`, `BlinkAuthWaveBackground`, `BlinkLogoMark`, `BlinkHeroArtwork`) and `BlinkTheme.swift` (`BlinkDashboardHeader`, `BlinkHeroBanner`, `BlinkCardModifier`) to the vivid deep royal sapphire (`#061D6E`) → electric blue (`#0B47E8` / `#0080FF`) → neon cyan (`#00F0FF`) colorway with diagonal light beams, glowing orbs, concentric radar rings, starlight sparkles, and the luminous Blink Eye beacon watermark.
- Upgraded frosted surface cards (`BlinkCardModifier`) to translucent white (`0.94` opacity) with luminous cyan border strokes so the vibrant aurora background remains prominent across every screen.
- Updated `docs/assets/blink-apple-banner.svg` and added `docs/design-reference/` visual reference screens to `README.md`.

### 2. Full-Viewport Backdrop Clipping & Layout Sizing Fixes
- Added `.frame(width: w, height: h).clipped()` inside `BlinkAuthWaveBackground` and `BlinkDashboardBackdrop` so overflowing orbs and radar rings cut off cleanly at the viewport bounds on iPhone, iPad, and Mac without stretching or squeezing (1:1 parity with Android `centerCrop`).
- Clipped the diagonal cyan light beam in `BlinkAuthWaveBackground` to `waveHeight` via `BottomWaveShape()`.
- Moved `GeometryReader` artwork layers in `BlinkDashboardHeader` and `BlinkHeroBanner` into `.background { ... }` on the `HStack` so headers compute intrinsic vertical height cleanly without clipping or over-expanding.

### 3. Spring, Haptic & Ambient Motion System
- Added spring press-down / release animations and `UIImpactFeedbackGenerator` haptic feedback to `BlinkPrimaryButtonStyle` and `BlinkSecondaryButtonStyle`.
- Added `.blinkEntrance(delay:)` staggered card entrance animations and `.blinkShake(trigger:)` validation error shakes across `LoginView`, `RegisterView`, `BroadcastView`, and all role dashboards.
- Animated root screen transitions in `RootRouterView.swift` and added guarded `repeatForever` ambient animations (`guard !pulse / !drift / !breathe else { return }`) to prevent duplicate animations on SwiftUI view re-appearance.
- Verified on GitHub Actions `macos-15` (Xcode 16.4): **29/29 XCTests passing, 0 Swift compiler warnings**.

---
## `v2.0.0-apple` — Complete Native iOS, iPadOS & Mac Port

### 1. Android → Apple Architectural Mapping
Every subsystem of the Android **Blink** platform was ported natively to Apple frameworks while preserving 100% REST API, ESP32 BLE GATT, mock dataset, and deep-blue visual identity parity:

| Android Component | Native Apple Port | Notes |
| :--- | :--- | :--- |
| `Retrofit` + `OkHttp` (`ApiClient.kt`) | `URLSession` `async/await` (`ApiClient.swift`) | Identical 21 REST routes, Bearer JWT auth header, and auto-mock switch |
| `MockBackendInterceptor.kt` | `MockBackendURLProtocol.swift` + `MockBackendStore` | Stateful in-memory 21-route `URLProtocol` with cross-role persistence |
| `EncryptedSharedPreferences` / `TokenManager.kt` | Apple Keychain (`Security`) + `UserDefaults` (`TokenManager.swift`) | Stores JWT in Keychain with safe simulator/CI fallback |
| `BleManager.kt` + `BleForegroundService.kt` + `BluetoothStateReceiver.kt` | `CoreBluetooth` `BleManager.swift` (`CBCentralManager` + State Restoration) | `bluetooth-central` background mode, auto-reconnect on `.poweredOn`, exponential backoff (`2s → 30s`), 20-item write-retry queue, 30s heartbeat timer |
| `WorkManager` `NotificationSyncWorker.kt` | `BGTaskScheduler` `NotificationSyncManager.swift` | 15-minute `BGAppRefreshTask` + local `UNUserNotificationCenter` banners |
| XML Layouts + Material 3 Deep-Blue Theme | SwiftUI (`BlinkTheme.swift`, `BlinkArtwork.swift`, 14 Views) | Exact Blink deep-blue palette (`#04123D` → `#0B5FFF` → `#00D4FF`), custom wave backdrops, vector logo, and 1024px AppIcon |
| JUnit 4 + Robolectric | `XCTest` (`BlinkTests/`) | Covers all 21 mock routes, cross-role mutations, BLE encoding/backoff/queue, Keychain session, and URL switching |

---

### 2. Feature Completeness
- **Authentication & Onboarding (`LoginView`, `RegisterView`, `ForgotPasswordSheet`):**
  - Role-based routing (`FAN` → `FanDashboardView`, `ARTIST` → `ArtistDashboardView`, `ADMIN` → `AdminDashboardView`).
  - One-tap **Quick Demo Sign-In** (`Fan`, `Artist`, `Admin`).
  - Account creation (`FAN` / `ARTIST`) and 2-step Password Recovery (demo code `123456`).
- **Blink Fan Hub (`FanDashboardView`):**
  - **Alerts (`NotificationsView`):** Pull-to-refresh live alerts, unread cyan indicator dot, tap-to-mark-read LED clear, external CTA links.
  - **My ESP32 (`Esp32View`):** CoreBluetooth scanner with RSSI, saved device auto-reconnect, **Save to Account**, **Forget ESP32** confirmation dialog, **Blink (`'1'`) / Solid On (`'2'`) / Off (`'0'`)** controls, and **Send Heartbeat Ping (`'H'`)**.
  - **Artists (`SubscriptionsView`):** Subscribed artist list, **Join with Invite Code** sheet (`SOLAR-2026`, `LUNA-VIP`, `KAI-LIVE`, `AURORA-99`), and unsubscribe.
- **Blink Studio (`ArtistDashboardView`):**
  - **Broadcast (`BroadcastView`):** Alert composer with title, message, optional CTA link/label, and segmented `Blink` / `Solid On` / `Off` LED picker.
  - **Invites (`InviteCodesView`):** Code generator with custom max uses and tap-to-copy via `UIPasteboard`.
  - **Analytics (`ArtistAnalyticsView`):** 2×2 metric cards + live fan roster with ESP32 connection status badges.
- **Blink Admin Console (`AdminDashboardView`):**
  - **Verify (`ArtistVerificationView`):** Creator queue with single-tap **Approve** / **Revoke** actions.
  - **Moderation (`ModerationView`):** Flagged broadcasts with **Dismiss** / **Remove Content** actions.
  - **BLE Fleet (`BleTelemetryView`):** Active / Blinking / Solid On counters, 24h disconnects & write retries, and live admin audit/device event feed.

---

### 3. Hardware & CoreBluetooth Parity (`firmware/esp32_command_node.ino`)
- Uses the exact same ESP32 firmware (`ESP32_Command_Node`, Service `0000FFE0-0000-1000-8000-00805F9B34FB`, Characteristic `0000FFE1-0000-1000-8000-00805F9B34FB`, ASCII commands `'0'`, `'1'`, `'2'`, `'H'`).
- Handles Apple's CoreBluetooth privacy model gracefully: persists `CBPeripheral.identifier` (UUID) for direct retrieval via `retrievePeripherals(withIdentifiers:)` and falls back to scanning by `ESP32_Command_Node` name when loading a profile saved from Android.

---

### 4. XcodeGen & macOS GitHub Actions CI
- Added `project.yml` (XcodeGen) targeting **iOS 17+ / iPadOS / Mac Catalyst** (`TARGETED_DEVICE_FAMILY: "1,2"`).
- Added `.github/workflows/ios-ci.yml` on `macos-15` to automatically generate `Blink.xcodeproj`, compile the SwiftUI app, and execute the full `XCTest` suite on an iOS Simulator on every push.
