import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:hisabwalla/core/constants/api_endpoints.dart';
import 'package:hisabwalla/core/network/dio_client.dart';
import 'package:hisabwalla/core/utils/logger.dart';

const String _kChannelId = 'hisabwalla_default';
const String _kChannelName = 'Hisabwalla Notifications';

final FlutterLocalNotificationsPlugin _localNotifications =
    FlutterLocalNotificationsPlugin();

bool _localNotificationsInitialized = false;

/// Creates the Android notification channel and initialises the local
/// notifications plugin. Called from main() after Firebase is ready so the
/// channel exists before any notification can arrive.
Future<void> initLocalNotifications() async {
  if (_localNotificationsInitialized) return;

  const AndroidInitializationSettings androidSettings =
      AndroidInitializationSettings('@mipmap/ic_launcher');

  await _localNotifications.initialize(
    const InitializationSettings(android: androidSettings),
  );

  if (Platform.isAndroid) {
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            _kChannelId,
            _kChannelName,
            description: 'Payment reminders and account alerts.',
            importance: Importance.max,
            enableVibration: true,
          ),
        );
  }

  _localNotificationsInitialized = true;
}

/// Displays a local notification banner for a foreground FCM message.
/// Android silently drops FCM notifications while the app is open unless
/// the app manually shows one via flutter_local_notifications.
Future<void> showForegroundNotification(RemoteMessage message) async {
  final notification = message.notification;
  if (notification == null) return;

  await _localNotifications.show(
    notification.hashCode,
    notification.title,
    notification.body,
    const NotificationDetails(
      android: AndroidNotificationDetails(
        _kChannelId,
        _kChannelName,
        channelDescription: 'Payment reminders and account alerts.',
        importance: Importance.max,
        priority: Priority.high,
      ),
    ),
  );
}

/// Manages FCM device token registration and notification permissions.
///
/// Call [initialize] once after the user is authenticated. It is safe to call
/// multiple times — subsequent calls are no-ops unless the token changes.
class PushNotificationService {
  PushNotificationService(this._dioClient);

  final DioClient _dioClient;
  String? _registeredToken;
  bool _listenerAttached = false;

  /// Requests notification permission, fetches the FCM token, and registers
  /// it with the backend.
  Future<void> initialize() async {
    try {
      final NotificationSettings settings =
          await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        logger.info('Push notification permission denied by user');
        return;
      }

      await initLocalNotifications();

      final String? token = await FirebaseMessaging.instance.getToken();
      if (token == null) {
        logger.warning('FCM token is null — skipping push token registration');
        return;
      }

      // Full token is printed so it can be copied from logcat and pasted into
      // Firebase Console → Cloud Messaging → Send test message.
      logger.info('━━━ FCM TOKEN ━━━\n$token\n━━━━━━━━━━━━━━━━');

      await _registerToken(token);

      if (!_listenerAttached) {
        FirebaseMessaging.instance.onTokenRefresh.listen(_registerToken);
        _listenerAttached = true;
      }
    } catch (e, st) {
      logger.error(e, message: 'Push notification init failed', stackTrace: st);
    }
  }

  /// Returns the current notification permission status.
  Future<AuthorizationStatus> getPermissionStatus() async {
    final settings =
        await FirebaseMessaging.instance.getNotificationSettings();
    return settings.authorizationStatus;
  }

  Future<void> _registerToken(String token) async {
    if (token == _registeredToken) return;
    try {
      await _dioClient.dio.post<void>(
        ApiEndpoints.pushToken,
        data: <String, dynamic>{
          'token': token,
          'platform': Platform.isAndroid ? 'android' : 'ios',
        },
      );
      _registeredToken = token;
      logger.info('FCM token registered with backend successfully');
    } catch (e) {
      logger.warning('FCM token registration failed: $e');
    }
  }
}
