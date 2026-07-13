# Decisions & Architectural Mocks - Rahbar

This document outlines the design decisions and mock boundaries implemented to ensure **Rahbar** operates offline and runs successfully on both Android and Web.

## 1. Local Database (sqflite with Web Fallback)
- **Choice**: `sqflite` (SQLite) is used for the ledger, cache, and directories on Mobile.
- **Web Fallback**: Since `sqflite` does not run natively on Web without complex WASM worker configurations, a `DatabaseService` abstraction handles data storage. On Android, it opens a real SQLite file database. On Web, it operates using an in-memory fallback list/map store. This ensures the app is fully testable and functional in the browser preview.

## 2. On-Device Image Classifier
- **Choice**: Mock classifier (`MockDiseaseClassifier`).
- **Logic**: Simulates leaf analysis using image color and pattern heuristics. It evaluates the image (analyzing green vs. yellow/brown hues) and returns realistic results for:
  - Apple Scab (Confidence 85%+)
  - Apple Powdery Mildew (Confidence 82%+)
  - Walnut Blight (Confidence 78%+)
  - Paddy Blast (Confidence 91%+)
- **Low Confidence**: If the image does not match leaf profiles (e.g. standard screenshots or other items), it correctly returns "Uncertain — consult your local agriculture extension officer" in under 2 seconds.
- **Location**: `lib/features/agent/disease_classifier.dart` marked with `// TODO: replace with tflite_flutter + trained model`.

## 3. On-Device Pesticide OCR & Verification
- **Choice**: Manual name search and OCR simulation.
- **Logic**: Farmers can input names or mock scan. The verifier queries a cached local registry of 5 approved products and 2 unapproved mock products.

## 4. Maps & Offline Caching
- **Choice**: `flutter_map` with OpenStreetMap (OSM) tile layer.
- **Offline Caching**: On Mobile, we implement a caching `TileProvider` that saves fetched tiles to local storage. On Web, the browser's native HTTP cache handles tile caching.

## 5. Local Notifications
- **Choice**: `flutter_local_notifications` for Android.
- **Web Fallback**: Web does not support native background notifications without worker permissions. When threshold weather rules trigger (temperature < 2°C), the app displays a prominent banner or modal alert to the user.

## 6. Weather Sync & Mandi Prices
- **Choice**: Mocked IMD Weather forecast and Mandi price table.
- **Logic**: Initialized offline with realistic weather structures. When online, the background sync service simulates pulling fresh data and updating the "last synced" timestamp.
