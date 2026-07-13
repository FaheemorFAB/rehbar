# Rahbar (Offline-First Agricultural Intelligence Agent)

Rahbar is an offline-first assistant app designed for farmers in Kashmir, India. Built with Flutter, it operates entirely offline in airplane mode.

## Core Features
1. **Dynamic Farm Agent**: A conversational chat interface combining crop advisory, color-based disease diagnostics, and pesticide verification.
2. **Pesticide Authenticity Check**: Scanner and lookup database matching batch/name against a local government registry whitelist.
3. **Farm Finance Ledger & Harvest Inventory**: Local database tracking cash transactions and harvest stocks, linked directly to logistics features.
4. **Government Schemes Filter**: Auto-filtered directory matching active Kashmiri schemes to the farmer's profile, including checklist progress.
5. **Storage Recommendation Engine**: Ranks cold storage units and calculates estimated store-vs-sell prices based on harvest quantities.

---

## Technical Stack
- **Framework**: Flutter 3.44.6
- **Local Storage**: SQLite (`sqflite`) with local memory fallbacks on Web.
- **Connectivity**: `connectivity_plus`
- **Maps**: `flutter_map` with OpenStreetMap.
- **Notifications**: `flutter_local_notifications` (Mobile) / In-App banners (Web).

---

## Getting Started

### Reload PATH (Windows Environment Fix)
If `flutter` is not recognized in your terminal, run the following PowerShell command to reload PATH from the registry:
```powershell
$env:Path = [System.Environment]::GetEnvironmentVariable("Path", "User") + ";" + [System.Environment]::GetEnvironmentVariable("Path", "Machine")
```

### Running the App
1. Get dependencies:
   ```bash
   flutter pub get
   ```
2. Run on Web (Replit/Browser Preview):
   ```bash
   flutter run -d chrome
   ```
3. Build for Android:
   ```bash
   flutter build apk
   ```

