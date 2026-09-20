import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'firebase_options.dart';
import 'api_client.dart';

/// Push notifications, now backed by a real Firebase project
/// (firebase_options.dart, generated via `flutterfire configure`).
class PushNotifications {
  PushNotifications._();

  static final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;

  /// Call once from main() before runApp.
  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (e) {
      // ignore: avoid_print
      print('[SGT Client] Push notifications unavailable: $e');
      return;
    }

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings();
    await _local.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
    );

    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(alert: true, badge: true, sound: true);

    // Foreground messages don't show a system notification by default —
    // this makes them show one, styled the same as any other alert.
    FirebaseMessaging.onMessage.listen(_showLocalNotification);

    final token = await messaging.getToken();
    if (token != null) {
      try {
        await ApiClient.instance.registerPushToken(token);
      } catch (_) {
        // Backend not reachable — fine, token registers on next success.
      }
    }

    messaging.onTokenRefresh.listen((newToken) {
      ApiClient.instance.registerPushToken(newToken).catchError((_) {});
    });
  }

  static Future<void> _showLocalNotification(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;

    const androidDetails = AndroidNotificationDetails(
      'sgt_alerts',
      'Site alerts',
      channelDescription: 'Alerts from your SGT patrol drone',
      importance: Importance.high,
      priority: Priority.high,
    );
    const details = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );

    await _local.show(
      notification.hashCode,
      notification.title,
      notification.body,
      details,
    );
  }
}
