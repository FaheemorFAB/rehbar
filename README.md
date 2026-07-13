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

---

## 3-Minute Hackathon Demo Script

Follow these steps to demonstrate the full offline capabilities of Rahbar:

1. **Step 1: Go Offline (Airplane Mode)**
   - Open Rahbar. Toggle the offline network switch or disconnect your internet.
   - Observe the prominent top banner showing: `Offline — showing cached data from [timestamp]`.

2. **Step 2: On-Device Diagnosis & Pesticide Check**
   - Tap **Agent** tab.
   - Tap **Diagnose** chip. Pick an image (or tap simulated camera). Receive an instant diagnosis (e.g. *Apple Scab - 88% confidence*) and treatment advice.
   - Tap **Verify Pesticide** chip. Scan/input a registered name (e.g., `Captan 50 WP` -> approved) and then a fake name (e.g., `Fake Spray` -> warning: unregistered).

3. **Step 3: Log Harvest Inventory**
   - Navigate to the **Ledger** tab.
   - Tap **Inventory** sub-tab.
   - Tap the **+ Add** button. Create a new harvest: `40 boxes` of `Apple`. Save.

4. **Step 4: Smart Supply-Chain Recommendation**
   - Switch to the **Storage** tab.
   - Observe that the list ranks the cold storage facilities based on your `Apple` inventory.
   - Inspect the store-vs-sell comparison calculator indicating the estimated cost benefit of cold-storing your 40 boxes of apples vs. selling them immediately at the Sopore mandi.

5. **Step 5: Scheme Profile Check**
   - Go to the **Schemes** tab.
   - Tap the **Farmer Profile** settings icon. Set your category to `Marginal` and land size to `1.5 hectares`.
   - Observe the scheme cards filter dynamically (e.g. PM-KISAN, KCC). Click **Documents Needed** to toggle checkoff items.

6. **Step 6: Reconnect & Sync**
   - Restore connectivity.
   - Observe the top banner shift to green: `Online — synchronized just now`. The weather forecast and mandi prices refresh with the current timestamp.
>>>>>>> 66df965 (feat: complete hackathon-winning AI redesign with custom weather/market views, settings, and Kanal/Marla support)
