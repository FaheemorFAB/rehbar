import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService extends ChangeNotifier {
  FlutterLocalNotificationsPlugin? _notificationsPlugin;
  bool _useNative = false;
  final List<String> _inAppAlerts = [];

  List<String> get inAppAlerts => _inAppAlerts;

  NotificationService() {
    _init();
  }

  Future<void> _init() async {
    if (kIsWeb) {
      _useNative = false;
      return;
    }

    try {
      _notificationsPlugin = FlutterLocalNotificationsPlugin();
      
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings();
      
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      final success = await _notificationsPlugin!.initialize(
        initSettings,
      );
      
      _useNative = success ?? false;
    } catch (e) {
      if (kDebugMode) print("Local notifications not supported or failed to init: $e. Using in-app alerts fallback.");
      _useNative = false;
    }
  }

  Future<void> showWarning({
    required int id,
    required String title,
    required String body,
  }) async {
    // Always add to in-app alerts list so the UI can display it
    _inAppAlerts.insert(0, "$title: $body");
    notifyListeners();

    if (_useNative && _notificationsPlugin != null) {
      const androidDetails = AndroidNotificationDetails(
        'crop_alerts_channel',
        'Crop Alerts',
        channelDescription: 'Offline warning threshold alerts for weather and pesticide issues.',
        importance: Importance.max,
        priority: Priority.high,
      );
      
      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(),
      );

      await _notificationsPlugin!.show(
        id,
        title,
        body,
        notificationDetails,
      );
    } else {
      if (kDebugMode) print("Show offline warning in-app fallback: $title - $body");
    }
  }

  void clearAlerts() {
    _inAppAlerts.clear();
    notifyListeners();
  }
}
