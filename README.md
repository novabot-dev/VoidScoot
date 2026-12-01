# VoidScoot (Swift / SwiftUI)

VoidScoot is a read-only iOS companion app scaffold for NAVEE scooters, based on static reverse-engineering notes in `C:\Users\novabot\re_workspace\NAVEE_REVERSE_ENGINEERING.txt`.

## Hard constraints

- **Swift + SwiftUI**, iOS 15.0+ target.
- **Dark mode UI by default**.
- **Read-only only**: no lock/unlock, no light toggle, no unit/mode writes, no control commands, no settings writes to the scooter.
- **No MPH/KMH toggle** and no unit switcher. The UI uses a single display format (km, km/h as labeled in the UI) and does not expose unit switching.
- **No faked protocol facts**: unconfirmed GATT UUIDs, checksum algorithm (`NSString(DT) validateHex:`), and discarded telemetry field meanings are isolated and marked `UNKNOWN`/`HYPOTHESIS`.

## Features

- Dark dashboard with read-only cards:
  - Live speed
  - Battery
  - Odometer / trip / total mileage
  - Dynamic remaining range (computed locally in Swift)
- Local remaining-range estimator uses live battery/telemetry + weather inputs (temperature, wind, condition) and mode-based estimation across all 3 modes (Eco/Standard/Sport, Modes 1/2/3). No data is sent to the scooter.
- Mock/simulated BLE & telemetry provider for local UI/logic testing.
- Read-only BLE client scaffold with protocol constants separated from unconfirmed details.

## Project layout

- `Sources/NaveeCore/` - models, protocol notes/constants, read-only decoder scaffolding, range estimator, mock provider.
- `Sources/NaveeCompanion/` - SwiftUI dark-mode dashboard.
- `Tests/NaveeCoreTests/` - unit tests for core logic.
- `.github/workflows/ci.yml` - macOS GitHub Actions build/test workflow.

## Build / CI

The GitHub Actions workflow builds the Swift package for an iOS Simulator destination with code signing disabled. A signed `.ipa` for a physical iPhone XR requires Apple Developer signing/provisioning (Xcode archive/export, team ID, provisioning profile, or Xcode Cloud/fastlane). This repo does not include signing credentials.

## Safety / legal

Use only with devices you own or have explicit permission to test. Protocol details are reverse-engineering notes; verify on real hardware/captures before relying on them.