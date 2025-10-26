import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  final FlutterLocalNotificationsPlugin notificationsPlugin = FlutterLocalNotificationsPlugin();
  bool _isTimeZonesInitialized = false;

  // Synchronous time zone initialization
  void _initializeTimeZones() {
    if (!_isTimeZonesInitialized) {
      try {
        tz.initializeTimeZones();
        _isTimeZonesInitialized = true;
      } catch (e) {
        print('Error initializing time zones: $e');
      }
    }
  }

  Future<void> initNotification() async {
    // Skip on web
    if (kIsWeb) {
      print('Notifications not supported on web.');
      return;
    }

    try {
      // Initialize time zones synchronously (non-blocking for main thread)
      _initializeTimeZones();

      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('app_icon');

      final DarwinInitializationSettings initializationSettingsIOS = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      final InitializationSettings initializationSettings = InitializationSettings(
        android: initializationSettingsAndroid,
        iOS: initializationSettingsIOS,
      );

      await notificationsPlugin.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: (NotificationResponse notificationResponse) async {
          // Handle notification tap here
        },
      );
    } catch (e) {
      print('Error initializing notifications: $e');
    }
  }

  Future<NotificationDetails?> notificationDetails() async {
    if (kIsWeb) return null;

    // Ensure time zones are initialized
    _initializeTimeZones();

    return const NotificationDetails(
      android: AndroidNotificationDetails(
        'channelId',
        'channelName',
        channelDescription: 'Channel for medication reminders',
        importance: Importance.max,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      ),
      iOS: DarwinNotificationDetails(),
    );
  }

  Future<void> showScheduledNotification({
    int id = 0,
    String? title,
    String? body,
    String? payload,
    required DateTime scheduledTime,
  }) async {
    if (kIsWeb) {
      print('Notifications not supported on web.');
      return;
    }

    if (scheduledTime.isBefore(DateTime.now())) {
      print('Scheduled time is in the past; skipping notification.');
      return;
    }

    try {
      final details = await notificationDetails();
      if (details == null) return;

      await notificationsPlugin.zonedSchedule(
        id,
        title ?? 'Medication Reminder',
        body ?? 'Time to take your dose!',
        tz.TZDateTime.from(scheduledTime, tz.local),
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: payload ?? 'default_payload',
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      print('Failed to schedule notification: $e');
    }
  }
}