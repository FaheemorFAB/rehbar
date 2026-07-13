import 'dart:async';
import 'package:flutter/foundation.dart';
import 'connectivity_service.dart';
import 'notification_service.dart';

class WeatherForecast {
  final double currentTemp;
  final double lowTemp;
  final double highTemp;
  final String condition;
  final String advisory;
  final DateTime timestamp;

  WeatherForecast({
    required this.currentTemp,
    required this.lowTemp,
    required this.highTemp,
    required this.condition,
    required this.advisory,
    required this.timestamp,
  });
}

class SyncService extends ChangeNotifier {
  final ConnectivityService _connectivityService;
  final NotificationService _notificationService;
  
  bool _isSyncing = false;
  WeatherForecast? _currentForecast;
  Timer? _syncTimer;

  bool get isSyncing => _isSyncing;
  WeatherForecast? get currentForecast => _currentForecast;

  SyncService(this._connectivityService, this._notificationService) {
    _init();
  }

  void _init() {
    // Seed initial cached forecast
    _currentForecast = WeatherForecast(
      currentTemp: 16.5,
      lowTemp: 4.0, // Default above threshold
      highTemp: 22.0,
      condition: 'Partly Cloudy',
      advisory: 'Spray schedule for Apple orchards: recommended to apply Hexaconazole for powdery mildew due to humid conditions.',
      timestamp: _connectivityService.lastSyncedTime ?? DateTime.now().subtract(const Duration(hours: 3)),
    );

    // Monitor connectivity changes to trigger opportunistic sync
    _connectivityService.addListener(_onConnectivityChanged);

    // Periodically simulate sync every 60 seconds if online
    _syncTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (_connectivityService.isOnline) {
        syncNow();
      }
    });
  }

  void _onConnectivityChanged() {
    if (_connectivityService.isOnline) {
      syncNow();
    }
  }

  Future<void> syncNow() async {
    if (_isSyncing) return;
    _isSyncing = true;
    notifyListeners();

    // Simulate network delay
    await Future.delayed(const Duration(milliseconds: 1500));

    final now = DateTime.now();
    await _connectivityService.updateSyncTime(now);

    // Update with fresh mock data
    _currentForecast = WeatherForecast(
      currentTemp: 14.0,
      lowTemp: 5.5, // Standard safe temperature
      highTemp: 21.0,
      condition: 'Clear Sky',
      advisory: 'Mandi price updates received. Sopore Apple market rates steady at ₹850-950 per box. Favorable picking conditions.',
      timestamp: now,
    );

    _isSyncing = false;
    notifyListeners();
  }

  // Helper method for demo: triggers frost alert by updating cached low temperature to 1.2°C offline
  void simulateFrostTrigger() {
    final now = DateTime.now();
    _currentForecast = WeatherForecast(
      currentTemp: 4.0,
      lowTemp: 1.2, // Below 2°C threshold!
      highTemp: 12.0,
      condition: 'Freezing Fog',
      advisory: 'CRITICAL WARNING: Temperature dropping rapidly. Frost risk high.',
      timestamp: now,
    );
    notifyListeners();

    // Fire the offline alert via notification service
    _notificationService.showWarning(
      id: 101,
      title: "Frost Risk Alert",
      body: "Expected low temp is 1.2°C. Protect young plants and cover saffron beds if necessary.",
    );
  }

  @override
  void dispose() {
    _connectivityService.removeListener(_onConnectivityChanged);
    _syncTimer?.cancel();
    super.dispose();
  }
}
