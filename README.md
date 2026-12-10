<p align="center">
  <img src="docs/assets/blink-apple-banner.svg" alt="Blink for Apple Devices — Native SwiftUI & CoreBluetooth" width="100%"/>
</p>

<p align="center">
  <a href="https://github.com/Vitaminchilled/PhoneappAPPLEPORT/actions/workflows/ios-ci.yml">
    <img src="https://github.com/Vitaminchilled/PhoneappAPPLEPORT/actions/workflows/ios-ci.yml/badge.svg" alt="Apple Build & XCTest CI"/>
  </a>
  <img src="https://img.shields.io/badge/Platform-iOS%2017%2B%20%7C%20iPadOS%20%7C%20macOS-0B47E8?style=flat-square&logo=apple&logoColor=white" alt="Apple Platforms"/>
  <img src="https://img.shields.io/badge/Language-Swift%205.9%20%2B%20SwiftUI-061D6E?style=flat-square&logo=swift&logoColor=white" alt="SwiftUI"/>
  <img src="https://img.shields.io/badge/Hardware-CoreBluetooth%20ESP32-0080FF?style=flat-square&logo=bluetooth&logoColor=white" alt="CoreBluetooth"/>
  <img src="https://img.shields.io/badge/XCTest%20Suite-29%2F29%20Passing-16A34A?style=flat-square" alt="XCTest Passing"/>
</p>

**Blink for Apple** (`PhoneappAPPLEPORT`) is the native **Swift / SwiftUI / CoreBluetooth** port of the **Blink IoT Fan Notification & ESP32 BLE LED Platform** (originally built for Android in [Vitaminchilled/Phoneapp](https://github.com/Vitaminchilled/Phoneapp)). It runs natively on **iPhone**, **iPad**, and **Mac (Catalyst / Apple Silicon)** with 1:1 API, ESP32 firmware, ultra-vibrant electric-blue & neon-cyan visual design, spring/haptic motion, and cross-role feature parity.

> 📋 See **[DEVLOG.md](DEVLOG.md)** for the full Android-to-Apple architectural mapping, visual/motion release notes, and engineering changelog.

---

## What's New in `v2.1.0-apple` — Ultra-Vibrant SwiftUI Artwork, Clipped Backdrops & Spring Motion

- **Ultra-Vibrant Electric-Blue & Neon-Cyan SwiftUI Artwork (`BlinkArtwork.swift`, `BlinkTheme.swift`):**
  - Upgraded `BlinkDashboardBackdrop`, `BlinkAuthWaveBackground`, `BlinkDashboardHeader`, and `BlinkHeroBanner` with a deep royal sapphire (`#061D6E`) → electric blue (`#0B47E8` / `#0080FF`) → neon cyan (`#00F0FF`) aurora gradient, diagonal electric light beams, glowing radial orbs, concentric radar rings, starlight sparkles, and a luminous Blink Eye + lightning bolt beacon watermark.
  - Upgraded frosted surface cards (`BlinkCardModifier`) to translucent crisp white (`0.94` opacity) with luminous cyan edge borders and soft elevation shadows so the vibrant background pops cleanly around every card.
- **Full-Viewport Edge-Clipped Backdrops (No Stretching):**
  - `BlinkAuthWaveBackground` and `BlinkDashboardBackdrop` render circular radar rings, orbs, and the Blink beacon at exact 1:1 aspect ratios and apply `.frame(width: w, height: h).clipped()` inside edge-to-edge `GeometryReader` canvases so overflow cuts off cleanly on iPhone, iPad, and Mac windows without squeezing.
  - Clipped the auth wave diagonal light beam strictly to `waveHeight` via `BottomWaveShape()`.
- **Native Spring & Haptic Micro-Interactions (`BlinkTheme.swift`, `RootRouterView.swift`, all 14 SwiftUI views):**
  - **Spring Button Styles + UIKit Haptics:** `BlinkPrimaryButtonStyle` and `BlinkSecondaryButtonStyle` deliver tactile press-down scale (`0.94x`), crisp spring release, and `UIImpactFeedbackGenerator` feedback.
  - **Staggered Entrance & Error Shake:** Added `.blinkEntrance(delay:)` for smooth cascading card appearances and `.blinkShake(trigger:)` for validation errors across `LoginView`, `RegisterView`, and `BroadcastView`.
  - **Ambient Artwork Motion:** Guarded `repeatForever` breathing/floating animations on `BlinkLogoMark`, `BlinkHeroArtwork`, `BlinkAuthWaveBackground`, and `BlinkDashboardBackdrop` (`guard !pulse / !drift / !breathe else { return }`), preventing duplicate animations on SwiftUI re-renders.
  - **Smooth Role & Tab Transitions:** Animated root routing in `RootRouterView` and moved `GeometryReader` header/banner artwork into `.background { ... }` so headers size naturally without vertical stretching.

---

## Visual Design & Screen Previews (1:1 UI Parity)

> *Note: Reference captures below were taken from the companion Blink Android `v2.1.0` build running the exact same colorway, vector motifs, cards, and role workflows. Blink for Apple reproduces every screen natively in SwiftUI (`BlinkTheme.swift` & `BlinkArtwork.swift`) for iOS 17+, iPadOS, and macOS.*

### Authentication & Onboarding (`LoginView`, `RegisterView`)
| Blink Sign-In (Cropped Backdrop & Quick Demo Roles) | Create Account (Fan / Artist) |
| :---: | :---: |
| <img src="docs/design-reference/01_login.png" alt="Blink Login Reference" width="270"/> | <img src="docs/design-reference/02_register.png" alt="Blink Register Reference" width="270"/> |

### Fan Hub (`FanDashboardView`)
| Live Alerts Feed (`NotificationsView`) | My ESP32 Beacon (`Esp32View`) | My Artists & Invites (`SubscriptionsView`) |
| :---: | :---: | :---: |
| <img src="docs/design-reference/03_fan_alerts.png" alt="Fan Hub Live Alerts Reference" width="250"/> | <img src="docs/design-reference/04_fan_esp32.png" alt="Fan Hub ESP32 Reference" width="250"/> | <img src="docs/design-reference/05_fan_artists.png" alt="Fan Hub Artists Reference" width="250"/> |

### Artist Studio (`ArtistDashboardView`)
| Broadcast Composer (`BroadcastView`) | Invite Codes (`InviteCodesView`) | Subscriber Analytics (`ArtistAnalyticsView`) |
| :---: | :---: | :---: |
| <img src="docs/design-reference/06_artist_broadcast.png" alt="Artist Broadcast Reference" width="250"/> | <img src="docs/design-reference/07_artist_invites.png" alt="Artist Invites Reference" width="250"/> | <img src="docs/design-reference/08_artist_analytics.png" alt="Artist Analytics Reference" width="250"/> |

### Admin Console (`AdminDashboardView`)
| Creator Verification (`ArtistVerificationView`) | Moderation Queue (`ModerationView`) | BLE Fleet Telemetry (`BleTelemetryView`) |
| :---: | :---: | :---: |
| <img src="docs/design-reference/09_admin_verify.png" alt="Admin Verify Reference" width="250"/> | <img src="docs/design-reference/10_admin_moderation.png" alt="Admin Moderation Reference" width="250"/> | <img src="docs/design-reference/11_admin_telemetry.png" alt="Admin Telemetry Reference" width="250"/> |

---
## System Architecture (Apple Native)

```mermaid
flowchart LR
    subgraph Apple["Blink Apple App (Swift 5.9 + SwiftUI)"]
        UI["Role Dashboards\nFan Hub • Artist Studio • Admin Console"]
        API["URLSession async/await (ApiClient)\nKeychain Bearer JWT"]
        MOCK["Stateful MockBackendURLProtocol\n(Active on Placeholder URL)"]
        BG["BGTaskScheduler\nNotificationSyncManager + UNUserNotifications"]
        BLE["CoreBluetooth BleManager\nState Restoration • Backoff • Write Queue"]
    end

    CLOUD["AWS API Gateway / Live Backend\n(Configured via BLINK_API_BASE_URL)"]
    ESP["ESP32 Command Node\nBLE GATT Service FFE0 / Char FFE1\n'1' Blink | '2' Solid | '0' Off | 'H' Heartbeat"]

    UI --> API
    BG --> API
    API -->|Placeholder URL| MOCK
    API -->|Custom API URL| CLOUD
    UI --> BLE
    BG --> BLE
    BLE <-->|CoreBluetooth GATT Write| ESP
```

---

## Key Features

### Multi-Role SwiftUI Dashboards
- **Blink Fan Hub (`FanDashboardView`):**
  - **Alerts:** Live creator alerts with cyan unread badges, CTA link buttons, pull-to-refresh, and tap-to-mark-read ESP32 LED clearing.
  - **My ESP32:** `CoreBluetooth` scanner with RSSI display, saved device auto-reconnect, **Save to Account** & **Forget ESP32**, manual **Blink / Solid On / Off** buttons, and **Heartbeat Ping**.
  - **Artists:** Subscribed artist list, **Join with Invite Code** sheet, and one-tap unsubscribe.
- **Blink Studio (`ArtistDashboardView`):**
  - **Broadcast:** Alert composer with optional link CTA and segmented `Blink` / `Solid On` / `Off` ESP32 LED mode picker.
  - **Invites:** Dynamic invite code generator with configurable max uses and tap-to-copy (`UIPasteboard`).
  - **Analytics:** Subscriber metrics grid (`Subscribers`, `Active ESP32s`, `Broadcasts Sent`, `Avg Open Rate`) and live fan hardware roster.
- **Blink Admin Console (`AdminDashboardView`):**
  - **Verify:** Creator verification queue with single-tap **Approve** and **Revoke** actions.
  - **Moderation:** Flagged broadcast queue with **Dismiss** and **Remove Content** actions.
  - **BLE Fleet:** Real-time active/blinking/solid-on node counters, 24h disconnects & write retries, and live admin audit trail.

### Apple Hardware & Background Stack
- **`CoreBluetooth` State Restoration (`BleManager`):** Configured with `UIBackgroundModes: bluetooth-central` and restore identifier `com.vitaminchilled.blink.ble.central` so BLE links survive backgrounding, auto-reconnect on Bluetooth power-on with exponential backoff (`2s → 30s`), and buffer LED writes in a 20-command retry queue.
- **`BGTaskScheduler` Periodic Sync (`NotificationSyncManager`):** Schedules 15-minute `BGAppRefreshTask` syncs (`com.vitaminchilled.blink.notificationsync`) to poll unread alerts, post local iOS notification banners, and update the ESP32 LED.
- **Apple Keychain (`TokenManager`):** Securely stores JWT auth tokens via `Security.framework`.
- **21-Endpoint Stateful Mock Backend (`MockBackendURLProtocol`):** Works out-of-the-box with zero cloud setup and automatically disables itself as soon as a live `BLINK_API_BASE_URL` is configured.

---

## Opening & Running in Xcode (macOS)

1. Install [Xcode 15/16+](https://developer.apple.com/xcode/) and [XcodeGen](https://github.com/yonaskolb/XcodeGen):
   ```bash
   brew install xcodegen
   ```
2. Clone this repo and generate `Blink.xcodeproj`:
   ```bash
   git clone https://github.com/Vitaminchilled/PhoneappAPPLEPORT.git
   cd PhoneappAPPLEPORT
   xcodegen generate
   open Blink.xcodeproj
   ```
3. Select an **iPhone**, **iPad**, or **My Mac (Designed for iPad / Mac Catalyst)** destination and press **⌘R** to run (or **⌘U** to run the `XCTest` suite).

> **Note on Bluetooth in Simulator:** The iOS Simulator does not emulate Bluetooth LE hardware, so `Esp32View` gracefully reports `Bluetooth LE not supported on this device (Simulator)`. To test live BLE scanning and ESP32 LED blinking, deploy to a physical iPhone, iPad, or Mac with Bluetooth enabled.

---

## Quick Demo Accounts & Invite Codes

On the **Blink** Sign-In screen, tap any **Quick Demo Sign-In** button (or sign in manually):

| Role | Email | Password | Experience |
| :--- | :--- | :--- | :--- |
| **Fan** | `fan@mock.com` | `password` | Blink Fan Hub (Alerts, My ESP32, Artists) |
| **Artist** | `artist@mock.com` | `password` | Blink Studio (Broadcast, Invites, Analytics) |
| **Admin** | `admin@mock.com` | `password` | Blink Admin Console (Verify, Moderation, BLE Fleet) |

- **Password Recovery Demo Code:** `123456`
- **Redeemable Fan Invite Codes:** `SOLAR-2026` • `LUNA-VIP` • `KAI-LIVE` • `AURORA-99` • `NOVA-2026`

---

## Connecting a Live Cloud Backend

Update `BLINK_API_BASE_URL` in [`Blink/Resources/Info.plist`](Blink/Resources/Info.plist) (or call `ApiClient.shared.updateBaseUrl(...)`) from the placeholder URL to your deployed AWS API Gateway / custom backend URL. `MockBackendURLProtocol` disables itself automatically when a non-placeholder URL is active.

---

## ESP32 Hardware Firmware (`firmware/esp32_command_node.ino`)

Flash [`firmware/esp32_command_node.ino`](firmware/esp32_command_node.ino) to your ESP32 board via Arduino IDE. Both Android and Apple Blink apps speak the exact same BLE GATT protocol:

- **Device Name:** `ESP32_Command_Node`
- **Service UUID:** `0000FFE0-0000-1000-8000-00805F9B34FB`
- **Characteristic UUID:** `0000FFE1-0000-1000-8000-00805F9B34FB`
- **Command Bytes:** `'0'` (`STATE_OFF`) • `'1'` (`STATE_BLINK`) • `'2'` (`STATE_ON`) • `'H'` (`HEARTBEAT`)

---

## Project Structure

```text
Blink-iOS/
├── .github/workflows/ios-ci.yml         # macOS XcodeGen + xcodebuild XCTest CI
├── project.yml                          # XcodeGen project specification (iOS / iPadOS / Mac)
├── Blink/
│   ├── App/                             # BlinkApp, BlinkAppDelegate, AppSessionStore, RootRouterView
│   ├── Models/                          # ApiModels (Codable DTOs for all 21 REST endpoints)
│   ├── Networking/                      # TokenManager (Keychain), ApiClient, MockBackendURLProtocol
│   ├── BLE/                             # BleManager (CoreBluetooth, State Restoration, Backoff, Write Queue)
│   ├── Sync/                            # NotificationSyncManager (BGTaskScheduler + UNUserNotifications)
│   ├── Theme/                           # BlinkTheme (Vibrant Palette & Spring Styles) & BlinkArtwork (Clipped Aurora/Beacon)
│   ├── Views/
│   │   ├── Auth/                        # LoginView, RegisterView, ForgotPasswordSheet
│   │   ├── Fan/                         # FanDashboardView, NotificationsView, Esp32View, SubscriptionsView
│   │   ├── Artist/                      # ArtistDashboardView, BroadcastView, InviteCodesView, ArtistAnalyticsView
│   │   └── Admin/                       # AdminDashboardView, ArtistVerificationView, ModerationView, BleTelemetryView
│   └── Resources/                       # Info.plist & Assets.xcassets (1024px Blink AppIcon + AccentColor)
├── BlinkTests/                          # XCTest suite (MockBackend, BleManager, TokenManager, ApiClient)
├── firmware/esp32_command_node.ino      # Shared ESP32 BLE GATT LED firmware
├── docs/
│   ├── assets/blink-apple-banner.svg # Vibrant GitHub README banner
│   └── design-reference/             # 11 visual reference screens (1:1 Blink UI parity)
├── DEVLOG.md
└── README.md
```
