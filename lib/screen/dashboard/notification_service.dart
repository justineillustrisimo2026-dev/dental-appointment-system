import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'app_settings.dart';

/// Real appointment alarms: the phone's operating system fires them,
/// even when the app is closed or the phone is locked.
///
/// Works on Android and iOS. Browsers cannot schedule background
/// notifications this way, so on web this class does nothing and the
/// in-app alarm (AppointmentAlarmCenter) is used while the page is open.
class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  /// Reason of the last failed schedule() call (for on-screen diagnosis).
  static String? lastError;

  static const String _channelId = 'appointment_alarm_v1';
  static const String _channelName = 'Appointment Alarms';
  static const String _channelDesc =
      'Reminders that ring before your dental appointment.';

  static const String _updatesId = 'booking_updates_v1';
  static const String _updatesName = 'Booking Updates';
  static const String _updatesDesc =
      'Confirmations, declines and refunds for your bookings.';

  /// Call once in main() before runApp().
  static Future<void> init() async {
    if (kIsWeb || _ready) return;

    tzdata.initializeTimeZones();

    const AndroidInitializationSettings android = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    // Permissions are requested later (when the patient turns the alarm on).
    const DarwinInitializationSettings ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _plugin.initialize(
      settings: const InitializationSettings(android: android, iOS: ios),
    );

    // Android: create the alarm channel (loud, vibrating, alarm sound usage).
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            _channelId,
            _channelName,
            description: _channelDesc,
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
            audioAttributesUsage: AudioAttributesUsage.alarm,
          ),
        );

    // Android: channel for booking updates (confirmed / declined / refund).
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            _updatesId,
            _updatesName,
            description: _updatesDesc,
            importance: Importance.high,
            playSound: true,
            enableVibration: true,
          ),
        );

    _ready = true;
  }

  /// Show a notification right now (booking confirmed, declined, refund...).
  /// Never throws: on web or if permission is missing it just does nothing.
  static Future<void> showNow({
    required String title,
    required String body,
  }) async {
    if (kIsWeb) return;
    if (!AppSettings.instance.allowBookingPush) return; // user turned it off
    try {
      await init();
      await _plugin.show(
        id: DateTime.now().millisecondsSinceEpoch.remainder(2000000000),
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _updatesId,
            _updatesName,
            channelDescription: _updatesDesc,
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
      );
    } catch (e) {
      lastError = e.toString();
    }
  }

  /// Ask the patient for notification + exact-alarm permission.
  /// Call this when they switch the alarm ON. Returns true if allowed.
  static Future<bool> requestPermissions() async {
    if (kIsWeb) return false;
    await init();

    bool granted = true;

    final AndroidFlutterLocalNotificationsPlugin? android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      granted = (await android.requestNotificationsPermission()) ?? false;
      // Android 12+: needed so the alarm rings at the exact minute.
      await android.requestExactAlarmsPermission();
    }

    final IOSFlutterLocalNotificationsPlugin? ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      granted =
          (await ios.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          )) ??
          false;
    }
    return granted;
  }

  /// Stable positive id for an appointment key (same key => same id).
  static int idFor(String key) {
    int hash = 0x811C9DC5; // FNV-1a
    for (final int unit in key.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7FFFFFFF;
    }
    return hash;
  }

  /// Schedule a real alarm notification at [when].
  /// Returns false if it could not be scheduled (web, past time, no permission).
  static Future<bool> schedule({
    required String key,
    required String title,
    required String body,
    required DateTime when,
  }) async {
    if (kIsWeb) return false;
    if (!AppSettings.instance.allowReminders)
      return false; // user turned it off
    await init();
    if (!when.isAfter(DateTime.now())) return false;

    final AndroidFlutterLocalNotificationsPlugin? android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final bool exact = android == null
        ? true
        : (await android.canScheduleExactNotifications()) ?? false;

    try {
      await _plugin.zonedSchedule(
        id: idFor(key),
        title: title,
        body: body,
        // same instant in time, expressed in UTC (no local-zone lookup needed)
        scheduledDate: tz.TZDateTime.from(when, tz.UTC),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: _channelDesc,
            importance: Importance.max,
            priority: Priority.high,
            category: AndroidNotificationCategory.alarm,
            audioAttributesUsage: AudioAttributesUsage.alarm,
            fullScreenIntent: true,
            playSound: true,
            enableVibration: true,
            vibrationPattern: Int64List.fromList(<int>[
              0,
              800,
              400,
              800,
              400,
              800,
            ]),
            // 4 = FLAG_INSISTENT: keeps ringing until the patient reacts
            additionalFlags: Int32List.fromList(<int>[4]),
            visibility: NotificationVisibility.public,
            ticker: 'Appointment reminder',
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
            interruptionLevel: InterruptionLevel.timeSensitive,
          ),
        ),
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        payload: key,
      );
      return true;
    } catch (e) {
      lastError = e.toString();
      debugPrint('NotificationService.schedule failed: $e');
      return false;
    }
  }

  /// Schedules a real alarm 1 minute from now so you can close the app,
  /// lock the phone and check that it buzzes.
  static Future<bool> scheduleTest() {
    return schedule(
      key: 'test_alarm',
      title: 'Test alarm',
      body:
          'If you can hear and feel this, appointment alarms work on this phone.',
      when: DateTime.now().add(const Duration(minutes: 1)),
    );
  }

  static Future<void> cancel(String key) async {
    if (kIsWeb) return;
    await init();
    await _plugin.cancel(id: idFor(key));
  }

  static Future<void> cancelAll() async {
    if (kIsWeb) return;
    await init();
    await _plugin.cancelAll();
  }
}
