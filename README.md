<p align="center">
  <img src="docs/assets/blink-apple-banner.svg" alt="Blink for Apple Devices — Native SwiftUI & CoreBluetooth" width="100%"/>
</p>

<p align="center">
  <a href="https://github.com/Vitaminchilled/PhoneappAPPLEPORT/actions/workflows/ios-ci.yml">
    <img src="https://github.com/Vitaminchilled/PhoneappAPPLEPORT/actions/workflows/ios-ci.yml/badge.svg" alt="Apple Build & XCTest CI"/>
  </a>
  <img src="https://img.shields.io/badge/Platform-iOS%2017%2B%20%7C%20iPadOS%20%7C%20macOS-E68443?style=flat-square&logo=apple&logoColor=white" alt="Apple Platforms"/>
  <img src="https://img.shields.io/badge/Language-Swift%205.9%20%2B%20SwiftUI-69707D?style=flat-square&logo=swift&logoColor=white" alt="SwiftUI"/>
  <img src="https://img.shields.io/badge/API-24%20REST%20Endpoints-B85E25?style=flat-square" alt="24 REST Endpoints"/>
  <img src="https://img.shields.io/badge/XCTest%20Suite-37%20Tests-2A9D7C?style=flat-square" alt="37 XCTest Cases"/>
</p>

**Blink for Apple** (`PhoneappAPPLEPORT`) is the native **Swift / SwiftUI / CoreBluetooth** port of the **Blink IoT Fan Notification, Invite-Group Community & Hardware Beacon Platform** (originally built for Android in [Vitaminchilled/Phoneapp](https://github.com/Vitaminchilled/Phoneapp)). It runs natively on **iPhone**, **iPad**, and **Mac (Catalyst / Apple Silicon)** with 1:1 API (all **24 REST endpoints**), ESP32 BLE GATT firmware, harmonized **Light Orange & Light Grey** SwiftUI design, interactive charts, and full cross-role feature parity.

> 📋 See **[DEVLOG.md](DEVLOG.md)** for the full Android-to-Apple architectural mapping, release notes, and engineering changelog.

---

## What's New in `v2.3.0-apple` — Named Invite Groups, Targeted Broadcasts, Interactive SwiftUI Charts & Admin Platform Analytics

- **Named Invite Code Groups & Group Detail Navigation (`InviteCodesView`, `InviteGroupDetailView`):** Create named invite groups with custom descriptions and seat limits, copy invite codes via `UIPasteboard`, pause/resume group redemptions (`PATCH /artist/invite-codes/{code}`), and drill into per-group KPIs, monthly activity graphs, and member ESP32 hardware & open-rate breakdowns (`GET /artist/invite-codes/{code}`).
- **Global & Group-Targeted Broadcast Composer (`BroadcastView`):** Broadcast to **All Subscribers (Global)** or any specific **Invite Code Group**, or launch directly from `InviteGroupDetailView` with the group pre-selected—preserving manual audience switches across tab transitions, guarding against silent global fallback on prefill load failure, and surfacing non-prefill group load warnings.
- **Native SwiftUI Charts (`BlinkMonthlyBarChartView`, `BlinkGroupBreakdownChartView`):** Custom gradient monthly broadcast bars overlaid with a green alert-open trend line (with narrow-viewport bar clamping and collision-aware value labels), plus interactive horizontal breakdown bars with top-leader accents and tap-to-drill-down navigation.
- **Admin Platform & Per-Artist Analytics (`BleTelemetryView`):** Inspect live BLE fleet health (active/blinking/solid-on counters, 24h disconnects, write retries, connection health & drop rate) alongside a **Global Platform vs. Approved Artist** scope picker with monthly trend graphs, artist/group comparison charts, fallback to `GET /admin/analytics`, and race-free refresh tracking.
- **Expanded 24-Endpoint Stateful Mock Backend (`MockBackendURLProtocol`):** Rich seeded dataset covering 12 artists, 8 DJ Nova invite groups (including pre-paused `STUDIO-BETA` and full `VINYL-VAULT`), 20 fan roster members, 12 visible + group-locked alerts, 5 pre-approved artists with 8-month histories, and synchronized ESP32 pair/unpair/unsubscribe/registration state.

---

## Visual Design & Screen Previews (1:1 UI Parity — Updated for `v2.3.0`)

> *Note: Reference captures below were taken from the companion Blink Android `v2.3.0` build running the exact same Light Orange & Light Grey colorway, vector motifs, interactive charts, and role workflows. Blink for Apple reproduces every screen natively in SwiftUI (`BlinkTheme.swift`, `BlinkArtwork.swift`, & `BlinkChartViews.swift`) for iOS 17+, iPadOS, and macOS.*

### Authentication & Onboarding (`LoginView`, `RegisterView`)
| Blink Sign-In (Quick Demo Roles) | Create Account (Fan / Artist) |
| :---: | :---: |
| <img src="docs/design-reference/01_login.png" alt="Blink Login Reference" width="270"/> | <img src="docs/design-reference/02_register.png" alt="Blink Register Reference" width="270"/> |

### Fan Hub (`FanDashboardView`)
| Live Alerts Feed (`NotificationsView`) | My ESP32 Beacon (`Esp32View`) | My Artists & Invite Groups (`SubscriptionsView`) |
| :---: | :---: | :---: |
| <img src="docs/design-reference/03_fan_alerts.png" alt="Fan Hub Live Alerts Reference" width="250"/> | <img src="docs/design-reference/04_fan_esp32.png" alt="Fan Hub ESP32 Reference" width="250"/> | <img src="docs/design-reference/05_fan_artists.png" alt="Fan Hub Artists Reference" width="250"/> |

### Artist Studio (`ArtistDashboardView`)
| Targeted Broadcast (`BroadcastView`) | Named Invite Groups (`InviteCodesView`) | Group Detail (`InviteGroupDetailView`) | Analytics Charts (`ArtistAnalyticsView`) |
| :---: | :---: | :---: | :---: |
| <img src="docs/design-reference/06_artist_broadcast.png" alt="Artist Targeted Broadcast Reference" width="210"/> | <img src="docs/design-reference/07_artist_invites.png" alt="Artist Invite Groups Reference" width="210"/> | <img src="docs/design-reference/12_artist_group_detail.png" alt="Artist Invite Group Detail Reference" width="210"/> | <img src="docs/design-reference/08_artist_analytics.png" alt="Artist Analytics Charts Reference" width="210"/> |

### Admin Console (`AdminDashboardView`)
| Creator Verification (`ArtistVerificationView`) | Moderation Queue (`ModerationView`) | BLE Fleet & Global Analytics (`BleTelemetryView`) | Per-Artist Drill-Down (`BleTelemetryView`) |
| :---: | :---: | :---: | :---: |
| <img src="docs/design-reference/09_admin_verify.png" alt="Admin Verify Reference" width="210"/> | <img src="docs/design-reference/10_admin_moderation.png" alt="Admin Moderation Reference" width="210"/> | <img src="docs/design-reference/11_admin_telemetry.png" alt="Admin Global Telemetry & Analytics Reference" width="210"/> | <img src="docs/design-reference/13_admin_artist_analytics.png" alt="Admin Per-Artist Analytics Reference" width="210"/> |

---

## System Architecture (Apple Native)

```mermaid
flowchart LR
    subgraph Apple["Blink Apple App (Swift 5.9 + SwiftUI)"]
        UI["Role Dashboards\nFan Hub • Artist Studio • Invite Group Detail • Admin Console"]
        CHARTS["Native SwiftUI Charts\nBlinkMonthlyBarChartView • BlinkGroupBreakdownChartView"]
        API["URLSession async/await (ApiClient)\n24 REST Endpoints • Keychain Bearer JWT"]
        MOCK["Stateful MockBackendURLProtocol\n(Active on Placeholder URL)"]
        BG["BGTaskScheduler\nNotificationSyncManager + UNUserNotifications"]
        BLE["CoreBluetooth BleManager\nState Restoration • Backoff • Write Queue"]
    end

    CLOUD["AWS API Gateway / Live Backend\n(Configured via BLINK_API_BASE_URL)"]
    ESP["ESP32 Command Node\nBLE GATT Service FFE0 / Char FFE1\n'1' Blink | '2' Solid | '0' Off | 'H' Heartbeat"]

    UI --> CHARTS
    UI --> API
    BG --> API
    API -->|Placeholder URL| MOCK
    API -->|Custom API URL| CLOUD
    UI --> BLE
    BG --> BLE
    BLE <-->|CoreBluetooth GATT Write| ESP
```

---

## Complete Feature Inventory

### 1. Authentication, Accounts & Keychain Security
- **Role-Based Sign-In (`LoginView` & `AppSessionStore`):** Email/password authentication with secure JWT storage in the Apple Keychain (`TokenManager` using `Security.framework`), automatic root routing (`RootRouterView`) to `FanDashboardView`, `ArtistDashboardView`, or `AdminDashboardView`, and tactile validation shakes.
- **Quick Demo Sign-In:** One-tap credential autofill buttons for **Fan**, **Artist**, and **Admin** demo accounts.
- **Account Registration (`RegisterView`):** Role-selectable **Fan** or **Artist** registration with duplicate-email handling (`409`), automatic Admin verification queue enrollment for new artists, and automatic fan roster + `NOVA-2026` invite group membership for new fans.
- **Password Recovery (`ForgotPasswordSheet`):** Guided two-step **Forgot Password → Reset Code & New Password** sheet (`POST /auth/forgot-password`, `POST /auth/reset-password`, demo code `123456`).
- **Session Logout:** Clears Keychain tokens, cancels scheduled background refreshes, disconnects CoreBluetooth, and returns cleanly to `LoginView`.

### 2. Blink Fan Hub (`FanDashboardView`)
- **Live Alerts Feed (`NotificationsView`):**
  - Displays alerts filtered by the fan's active artist subscriptions and redeemed invite group memberships, with **Artist & Invite Group source pills**, unread highlight badges, and formatted dates (`BlinkDateFormatter`).
  - **Tap-to-Mark-Read & Automatic LED Clearing:** Marks alerts read (`PUT /fan/notifications/{id}/read`) and automatically sends `OFF` to the paired ESP32 once all alerts are read.
  - **Interactive CTA Link Buttons & Pull-to-Refresh:** Opens validated `http://` / `https://` action URLs and triggers `BLINK` on unread alerts.
- **My ESP32 Beacon (`Esp32View`):**
  - **`CoreBluetooth` Peripheral Scanner:** Discovers nearby ESP32 devices with live RSSI signal readings and gracefully handles Simulator environments without BLE hardware.
  - **Account-Synced Pairing & Unpairing:** Persists paired device UUID/MAC & Bluetooth name to the backend (`PUT /fan/profile/esp32`), auto-reconnects on launch, and supports **Forget ESP32** (`DELETE /fan/profile/esp32`) with synchronized telemetry and group ESP32 counts.
  - **Manual LED Controls:** One-tap **Blink (`'1'`)**, **Solid On (`'2'`)**, **Off (`'0'`)**, and **Heartbeat Ping (`'H'`)** actions with haptic feedback.
- **My Artists & Invite Groups (`SubscriptionsView`):**
  - **Invite Code Redemption (`POST /fan/subscriptions/join`):** Join sheet supporting all seeded and newly created invite codes (idempotent on duplicate redemptions; enforces active status and seat limits).
  - **Group-Enriched Artist Cards:** Shows stage name, bio, subscription date, **Invite Group badge & code**, group description, member count, and one-tap **Unsubscribe** (`DELETE /fan/subscriptions/{artistId}`) that removes associated group memberships and hides unsubscribed alerts.

### 3. Blink Artist Studio (`ArtistDashboardView`)
- **Global & Group-Targeted Broadcast Composer (`BroadcastView`):**
  - Compose title, multiline message, optional validated `http://`/`https://` CTA link & button label, and segmented **ESP32 LED Mode** (`Blink`, `Solid On`, `Off`).
  - **Target Audience Picker:** Choose **All Subscribers (Global)** or any specific **Invite Code Group** with real-time member and ESP32 count hints.
  - **Safe Prefill Routing:** Launching from `InviteGroupDetailView` prefills the target group once per request ID without clobbering manual audience switches across tab changes, blocks silent global fallback when a prefilled group cannot be loaded, and surfaces load warnings if invite groups fail to fetch.
- **Named Invite Code Groups (`InviteCodesView`):**
  - Create named invite groups with **Group Name**, optional **Description**, and configurable **Max Uses** (`POST /artist/invite-codes`).
  - Lists every group with **Active / Paused** status capsules, seat usage (`uses/maxUses`), connected ESP32 count, broadcasts sent, expiration date, one-tap **Copy** (`UIPasteboard`), and tap-to-open **Invite Group Detail**.
- **Invite Group Detail (`InviteGroupDetailView`):**
  - **Actions:** Copy code, **Pause / Resume Code** (`PATCH /artist/invite-codes/{code}` with full response metadata merging), and **Broadcast Alert to This Group** (dismisses and switches directly to `BroadcastView` with the group prefilled).
  - **2x2 KPI Grid:** Seats used, active ESP32s, broadcasts sent, and average open rate.
  - **Group Activity Over Time Chart:** Monthly broadcasts vs. alert opens rendered via `BlinkMonthlyBarChartView`.
  - **Per-Member Hardware & Engagement List:** Shows member name, email, **ESP32 Connected / No ESP32** pill, paired device name & MAC, alerts opened/received with clamped open percentage, join date, and last active time.
- **Subscriber Analytics (`ArtistAnalyticsView`):**
  - **2x2 KPI Grid:** Subscribers, active ESP32s, broadcasts sent, and average open rate with pull-to-refresh and generation-guarded concurrency.
  - **Monthly Activity Chart (`BlinkMonthlyBarChartView`):** Broadcast bars + alert-open trend line by month.
  - **Interactive Invite Group Breakdown (`BlinkGroupBreakdownChartView`):** Tap any group bar to navigate directly into `InviteGroupDetailView`.
  - **Fan Hardware Roster:** Displays every subscriber, join date, group/code tag, and ESP32 connection pill.

### 4. Blink Admin Console (`AdminDashboardView`)
- **Creator Verification Queue (`ArtistVerificationView`):** Lists pending, approved, and revoked creators with one-tap **Approve** and **Revoke** actions (`PATCH /admin/artists/{id}/verify`) that update Platform Analytics and audit events immediately.
- **Content Moderation Queue (`ModerationView`):** Reviews flagged broadcasts with **Dismiss** and **Remove Content** (`POST /admin/moderation/{id}/action`), removing offending broadcasts from fan inboxes on removal.
- **BLE Fleet & Platform Analytics (`BleTelemetryView`):**
  - **Fleet Health Header:** Active, Blinking, and Solid-On node pills plus 24h disconnects, write retries, computed **Connection Health %**, and **Drop Rate %**.
  - **Global vs. Approved-Artist Scope Picker:** Toggle between **Global Platform** totals and any individual **Approved Artist** (`GET /admin/telemetry/ble` with fallback to `GET /admin/analytics`), with one-tap **View Global** reset and race-free refresh generation tracking.
  - **Interactive Charts:** Global/per-artist monthly bar+trend charts and horizontal breakdown charts (tap any approved artist row in Global view to drill into that artist's charts and invite groups).
  - **Recent Events & Audit Log:** Chronological log of BLE ACKs, device pair/unpair events, invite pause/resume events, artist verifications, and moderation actions.

### 5. Apple Hardware, Background Stack & Visual Polish
- **`CoreBluetooth` State Restoration (`BleManager`):** Configured with `UIBackgroundModes: bluetooth-central` and restore identifier `com.vitaminchilled.blink.ble.central`, exponential reconnect backoff (`2s → 30s`), and a 20-command retry write queue.
- **`BGTaskScheduler` Periodic Sync (`NotificationSyncManager`):** Schedules 15-minute `BGAppRefreshTask` syncs (`com.vitaminchilled.blink.notificationsync`) to poll unread alerts, post local `UNUserNotificationCenter` banners, and sync the ESP32 LED.
- **Harmonized Light Orange & Light Grey SwiftUI Theme (`BlinkTheme.swift`, `BlinkArtwork.swift`):** Edge-clipped vector/gradient backdrops, frosted cards, spring/haptic button styles (`BlinkHaptics`), staggered card entrances, validation shakes, and flexible `Codable` DTOs supporting both Blink and PRD JSON field aliases.
- **24-Endpoint Stateful Mock Backend (`MockBackendURLProtocol`):** Works out-of-the-box with zero server setup and automatically disables itself when a live `BLINK_API_BASE_URL` is configured.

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
3. Select an **iPhone**, **iPad**, or **My Mac (Designed for iPad / Mac Catalyst)** destination and press **⌘R** to run (or **⌘U** to run the **37-test `XCTest` suite**).

> **Note on Bluetooth in Simulator:** The iOS Simulator does not emulate Bluetooth LE hardware, so `Esp32View` gracefully reports `Bluetooth LE not supported on this device (Simulator)`. To test live BLE scanning and ESP32 LED blinking, deploy to a physical iPhone, iPad, or Mac with Bluetooth enabled.

---

## Quick Demo Accounts & Invite Codes

On the **Blink** Sign-In screen, tap any **Quick Demo Sign-In** button (or sign in manually):

| Role | Email | Password | Experience |
| :--- | :--- | :--- | :--- |
| **Fan** | `fan@mock.com` | `password` | Blink Fan Hub (Alerts, My ESP32, Artists) |
| **Artist** | `artist@mock.com` | `password` | Blink Studio (Broadcast, Invite Groups, Group Details, Analytics) |
| **Admin** | `admin@mock.com` | `password` | Blink Admin Console (Verify, Moderation, BLE Fleet & Platform Analytics) |

- **Password Recovery Demo Code:** `123456`
- **External Artist Invite Codes:** `SOLAR-2026` • `LUNA-VIP` • `KAI-LIVE` • `AURORA-99`
- **DJ Nova Invite Groups:** `NOVA-2026` • `VIP-BACKSTAGE` • `SYNTH-CREW` • `BLINK-EARLY` • `STUDIO-BETA` (paused) • `VINYL-VAULT` (full 10/10)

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
│   ├── Models/                          # ApiModels (Codable DTOs for all 24 REST endpoints + BlinkDateFormatter)
│   ├── Networking/                      # TokenManager (Keychain), ApiClient, MockBackendURLProtocol
│   ├── BLE/                             # BleManager (CoreBluetooth, State Restoration, Backoff, Write Queue)
│   ├── Sync/                            # NotificationSyncManager (BGTaskScheduler + UNUserNotifications)
│   ├── Theme/                           # BlinkTheme (Light Orange & Light Grey Palette & Haptics) & BlinkArtwork
│   ├── Views/
│   │   ├── Auth/                        # LoginView, RegisterView, ForgotPasswordSheet
│   │   ├── Components/                  # BlinkChartViews (BlinkMonthlyBarChartView, BlinkGroupBreakdownChartView)
│   │   ├── Fan/                         # FanDashboardView, NotificationsView, Esp32View, SubscriptionsView
│   │   ├── Artist/                      # ArtistDashboardView, BroadcastView, InviteCodesView, InviteGroupDetailView, ArtistAnalyticsView
│   │   └── Admin/                       # AdminDashboardView, ArtistVerificationView, ModerationView, BleTelemetryView
│   └── Resources/                       # Info.plist & Assets.xcassets (1024px Blink AppIcon + AccentColor)
├── BlinkTests/                          # 37 XCTest cases across 6 test files (MockBackend, BleManager, TokenManager, ApiClient, AppSessionStore, NotificationSyncManager)
├── firmware/esp32_command_node.ino      # Shared ESP32 BLE GATT LED firmware
├── docs/
│   ├── assets/blink-apple-banner.svg    # Vibrant GitHub README banner
│   └── design-reference/                # 13 visual reference screens (1:1 Blink UI parity)
├── DEVLOG.md
└── README.md
```
