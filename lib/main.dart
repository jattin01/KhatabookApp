import 'dart:async';
import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:hisabwalla/app/app.dart';
import 'package:hisabwalla/core/services/push_notification_service.dart';
import 'package:hisabwalla/core/utils/logger.dart';
import 'package:hisabwalla/firebase_options.dart';
import 'package:hisabwalla/injection/injection_container.dart';
import 'package:flutter/material.dart';

/// Handles FCM messages arriving when the app is terminated or in background.
/// Must be a top-level function annotated with @pragma('vm:entry-point').
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

/// Application entrypoint.
void main() {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      // Background/terminated message handler — must be registered before runApp.
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

      // Create the notification channel early so it exists before any
      // foreground message arrives.
      await initLocalNotifications();

      // Foreground handler: Firebase on Android does NOT auto-display a
      // notification banner while the app is open — we do it manually.
      FirebaseMessaging.onMessage.listen(showForegroundNotification);

      await configureDependencies();

      FlutterError.onError = (FlutterErrorDetails details) {
        logger.error(
          details.exception,
          message: 'Unhandled Flutter framework error',
          stackTrace: details.stack,
        );
      };

      PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
        logger.error(
          error,
          message: 'Unhandled platform error',
          stackTrace: stack,
        );
        return true;
      };

      runApp(const App());
    },
    (Object error, StackTrace stack) {
      logger.error(
        error,
        message: 'Unhandled async error',
        stackTrace: stack,
      );
    },
  );
}
