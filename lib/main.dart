import 'dart:developer';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:jaidem/core/data/injection.dart';
import 'package:jaidem/core/data/services/push_notification_service.dart';
import 'package:jaidem/features/goals/data/services/goal_reminder_service.dart';
import 'package:jaidem/firebase_options.dart';
import 'core/app/app.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  await initInjections();

  runApp(const App());

  // Simulator screenshot runs (integration_test/screenshots_test.dart) pass
  // SCREENSHOTS=true so the system permission dialog never covers the app.
  if (const bool.fromEnvironment('SCREENSHOTS')) return;

  // Permission prompts and notification services must not hold up the first frame.
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    try {
      await PushNotificationService().initialize();
      await GoalReminderService().createChannel();
    } catch (error, stackTrace) {
      log('Notification initialization failed',
          name: 'AppStartup', error: error, stackTrace: stackTrace);
    }
  });
}
