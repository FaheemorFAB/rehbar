import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ConnectivityService extends ChangeNotifier {
  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  bool _isSystemOnline = true;
  bool _manualOfflineOverride = false;
  DateTime? _lastSyncedTime;

  ConnectivityService() {
    _init();
  }

  bool get isOnline => _manualOfflineOverride ? false : _isSystemOnline;
  bool get manualOfflineOverride => _manualOfflineOverride;
  DateTime? get lastSyncedTime => _lastSyncedTime;

  Future<void> _init() async {
    // Load last sync time
    final prefs = await SharedPreferences.getInstance();
    final syncMs = prefs.getInt('last_synced_time_ms');
    if (syncMs != null) {
      _lastSyncedTime = DateTime.fromMillisecondsSinceEpoch(syncMs);
    } else {
      _lastSyncedTime = DateTime.now().subtract(const Duration(hours: 3)); // Seed default
    }

    // Check initial connectivity
    try {
      final results = await _connectivity.checkConnectivity();
      _updateStatus(results);
    } catch (e) {
      if (kDebugMode) print("Error checking initial connectivity: $e");
    }

    // Listen to changes
    _subscription = _connectivity.onConnectivityChanged.listen((results) {
      _updateStatus(results);
    });
  }

  void _updateStatus(List<ConnectivityResult> results) {
    // If any connection exists and it is not 'none'
    final hasConnection = results.isNotEmpty && results.any((result) => result != ConnectivityResult.none);
    if (_isSystemOnline != hasConnection) {
      _isSystemOnline = hasConnection;
      notifyListeners();
    }
  }

  void toggleManualOverride() {
    _manualOfflineOverride = !_manualOfflineOverride;
    notifyListeners();
  }

  Future<void> updateSyncTime(DateTime time) async {
    _lastSyncedTime = time;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('last_synced_time_ms', time.millisecondsSinceEpoch);
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
