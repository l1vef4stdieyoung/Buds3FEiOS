<p align="center">
  <img src="Buds3FEiOS/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="128" height="128" alt="Buds3FEiOS App Icon" style="border-radius: 28px;" />
</p>

<h1 align="center">Buds3FEiOS</h1>

<p align="center">
  A native <strong>iOS 26 Liquid Glass</strong> companion app for <strong>Samsung Galaxy Buds3 FE</strong> — automatic connection detection, battery monitoring, Home &amp; Lock Screen widgets, and a toggleable Live Activity.
</p>

<p align="center">
  <img alt="iOS 26+" src="https://img.shields.io/badge/iOS-26%2B-0A84FF?style=flat-square&logo=apple&logoColor=white" />
  <img alt="Swift 6" src="https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white" />
  <img alt="UI" src="https://img.shields.io/badge/Design-Liquid%20Glass-34D399?style=flat-square" />
  <img alt="Sideload" src="https://img.shields.io/badge/Install-iloader%20%2F%20IPA-6366F1?style=flat-square" />
<a href="LICENSE"><img src="https://img.shields.io/github/license/l1vef4stdieyoung/Buds3FEiOS?color=yellow" alt="License: MIT"></a>
</p>

---

## Highlights

- **Pure iOS 26 Liquid Glass UI** — Built natively with `GlassEffectContainer`, `.glassEffect(...)`, `.glassEffectID(...)`, and `.buttonStyle(.glass)` over an adaptive ambient backdrop, supporting Light Mode, Dark Mode, and Dynamic Type.
- **Automatic State Switching** — Instantly displays the live battery dashboard when your Buds3 FE connect, and transitions smoothly to a clean **"Buds aren't connected"** screen with quick Bluetooth setup steps when disconnected.
- **Widgets Everywhere** — Full WidgetKit support built with `containerBackground(for: .widget)` and `.widgetAccentable()` for iOS 26 clear/tinted Home Screens.
- **Toggleable Dynamic Island & Live Activity** — Turn Live Activities on or off anytime from the floating glass control bar or **Settings**.
- **Built-in BLE Diagnostics** — Inspect live CoreBluetooth state, connected audio outputs, and raw hex packets (`0x0075`, `0xFE2C`, `0x180F`) right inside the app.
- **Lightweight App ID Footprint** — Only **2 App IDs** (main app + single widget/Live Activity extension), ideal for free Apple ID sideloading.

## Surfaces & Widgets

| Surface | Supported Styles |
| --- | --- |
| **Main App** | Connected Dashboard (L/R/Case gauges + Swift Charts trend) & Disconnected state |
| **Home Screen** | Small & Medium widgets |
| **Lock Screen** | Circular gauge, Rectangular status panel & Inline readout |
| **Dynamic Island** | Compact, Minimal, Expanded & Lock Screen banner (toggleable) |

## Download & Install with `iloader`

1. Go to the [**Releases**](../../releases/latest) page and download **`Buds3FEiOS.ipa`**.
   - Every push to `main` automatically builds and updates the `latest` release using GitHub Actions (`macos-26` + Xcode 26).
   - Pushing a version tag like `v1.0.0` publishes a versioned release.
2. Open **`iloader`** on your computer and select **`Buds3FEiOS.ipa`**.
3. **Keep app extensions enabled** when signing so Home Screen widgets, Lock Screen widgets, and Live Activities are included.
4. On your iPhone:
   - Enable **Settings → Privacy & Security → Developer Mode** (if prompted) and restart.
   - Trust your developer certificate in **Settings → General → VPN & Device Management**.
5. Open **Buds3FEiOS**, allow Bluetooth access, and connect your Galaxy Buds3 FE.

> **Tip:** Apps signed with a free Apple ID expire after **7 days** — refresh in `iloader` to keep Buds3FEiOS running. Both targets share state through the App Group `group.com.buds3feios.app`.

## How Bluetooth Telemetry Works on iOS

Stock iOS prevents third-party apps from opening Classic Bluetooth RFCOMM sockets (used by Samsung's Android companion app). Buds3FEiOS uses every sanctioned iOS source instead:

| Source | What It Provides |
| --- | --- |
| `AVAudioSession` Route Monitor | Reliable connected/disconnected detection for audio & calls |
| GATT Battery Service (`0x180F` / `0x2A19` & `0x2A1B`) | Exact battery % and charging state when exposed over BLE |
| Google Fast Pair (`0xFE2C`) | Unencrypted L/R/Case battery frames when broadcast |
| Samsung Manufacturer Data (`0x0075`) | Case lid-open detection via payload length changes |

> **Honest Telemetry:** Buds3FEiOS never guesses or fabricates percentages. If your firmware encrypts passive BLE battery bytes and doesn't expose `0x180F`, the app shows **Audio Connected** alongside a quick link to **Diagnostics** and a reminder to check the built-in iOS **Batteries** widget.

## Build Yourself

### GitHub Actions (Recommended — no Mac needed)

1. Push this repo to GitHub on `main` (or push a tag like `v1.0.0`).
2. **Actions → Build & Release IPA** compiles the project on `macos-26` with Xcode 26.
3. Download **`Buds3FEiOS.ipa`** from **Releases** (or from the workflow **Artifacts**).
4. Optional: Trigger the workflow manually (`workflow_dispatch`) to pass a custom `bundle_id_prefix`.

### Local Build on macOS

```bash
brew install xcodegen
xcodegen generate
open Buds3FEiOS.xcodeproj
```

## Project Layout

```text
├── project.yml                         # XcodeGen spec (iOS 26.0, Swift 6.0)
├── .github/workflows/build-ipa.yml     # Automated macOS-26 build & Release publisher
├── Shared/                             # Models, App Group store, Live Activity attributes, theme & artwork
├── Buds3FEiOS/                          # Main app (CoreBluetooth, AVAudioSession, Liquid Glass UI)
└── Buds3FEiOSWidgets/                   # Home Screen, Lock Screen & Dynamic Island widgets
```

## Troubleshooting

- **Renamed earbuds aren't detected automatically:** Open **Settings** inside Buds3FEiOS and pick your device from the connected Bluetooth outputs list.
- **Widgets don't appear or stay blank:** Re-install via `iloader` with **extensions enabled** and verify the App Group (`group.com.buds3feios.app`) wasn't stripped during signing.
- **No L/R/Case percentages shown:** Open **Diagnostics** (waveform icon) while your buds are connected or with the case lid open to see which BLE services and raw packets your firmware broadcasts.
