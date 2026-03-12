import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart' as fln;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;

import '../router.dart';

enum NotificationCategory { general, reminder, success, error }

/// Notification service for local and push notifications
class NotificationService {
  final Ref _ref;
  final fln.FlutterLocalNotificationsPlugin _notificationsPlugin =
      fln.FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  NotificationService(this._ref);

  /// Initialize notification service
  Future<void> initialize() async {
    if (_isInitialized) return;

    // Initialize timezone
    tz.initializeTimeZones();

    // Android initialization settings
    const androidSettings = fln.AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    // iOS initialization settings
    const iosSettings = fln.DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = fln.InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notificationsPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    _isInitialized = true;
  }

  /// Handle notification tap
  void _onNotificationTapped(fln.NotificationResponse response) {
    final payload = response.payload;
    if (payload != null && payload.isNotEmpty) {
      try {
        // Assume payload is a route string for now, or JSON with a route key
        // Example: "/career" or "{"route": "/career"}"
        final router = _ref.read(goRouterProvider);
        if (payload.startsWith('/')) {
          router.push(payload);
        } else if (payload.contains('"route":')) {
          // Semi-naive JSON check
          final routeMatch = RegExp(r'"route":\s*"([^"]+)"').firstMatch(payload);
          final route = routeMatch?.group(1);
          if (route != null) {
            router.push(route);
          }
        }
      } catch (e) {
        print('Error navigating from notification: $e');
      }
    }
  }

  /// Request notification permissions
  Future<bool> requestPermissions() async {
    final androidPlugin = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          fln.AndroidFlutterLocalNotificationsPlugin
        >();

    final iosPlugin = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          fln.IOSFlutterLocalNotificationsPlugin
        >();

    bool? androidGranted = false;
    if (androidPlugin != null) {
      androidGranted = await androidPlugin.requestNotificationsPermission();
    }

    bool? iosGranted = false;
    if (iosPlugin != null) {
      iosGranted = await iosPlugin.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
    }

    return (androidGranted ?? false) || (iosGranted ?? false);
  }

  /// Show immediate notification
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
    NotificationCategory category = NotificationCategory.general,
  }) async {
    if (!_isInitialized) await initialize();

    const androidDetails = fln.AndroidNotificationDetails(
      'orbit_channel',
      'Orbit Notifications',
      channelDescription: 'Wellness reminders and updates',
      importance: fln.Importance.high,
      priority: fln.Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = fln.DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = fln.NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notificationsPlugin.show(id, title, body, details, payload: payload);
  }

  /// Schedule daily reminder
  Future<void> scheduleDailyReminder({
    required int id,
    required String title,
    required String body,
    required TimeOfDay time,
    String? payload,
  }) async {
    if (!_isInitialized) await initialize();

    const androidDetails = fln.AndroidNotificationDetails(
      'orbit_reminders',
      'Daily Reminders',
      channelDescription: 'Daily wellness check-ins',
      importance: fln.Importance.defaultImportance,
      priority: fln.Priority.defaultPriority,
    );

    const iosDetails = fln.DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = fln.NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    // Schedule at specific time daily
    await _notificationsPlugin.zonedSchedule(
      id,
      title,
      body,
      _nextInstanceOfTime(time),
      details,
      payload: payload,
      androidScheduleMode: fln.AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          fln.UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: fln.DateTimeComponents.time,
    );
  }

  /// Calculate next occurrence of a time
  tz.TZDateTime _nextInstanceOfTime(TimeOfDay time) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    return scheduledDate;
  }

  /// Cancel a specific notification
  Future<void> cancelNotification(int id) async {
    await _notificationsPlugin.cancel(id);
  }

  /// Cancel all notifications
  Future<void> cancelAllNotifications() async {
    await _notificationsPlugin.cancelAll();
  }

  /// Send motivational quote
  Future<void> sendMotivationalQuote(String quote) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch,
      title: 'Daily Inspiration',
      body: quote,
      category: NotificationCategory.reminder,
    );
  }

  /// Send goal achievement notification
  Future<void> sendGoalAchievement(String goalTitle) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch,
      title: '🎉 Goal Achieved!',
      body: 'Congratulations! You\'ve completed: $goalTitle',
      category: NotificationCategory.success,
    );
  }

  /// Send wellness check-in reminder
  Future<void> sendWellnessCheckInReminder() async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch,
      title: 'Wellness Check-in',
      body: 'How are you feeling today? Take a moment to journal.',
      payload: '/journal', // Navigate to journal on tap
      category: NotificationCategory.reminder,
    );
  }
}

/// Provider for NotificationService
final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService(ref);
});
