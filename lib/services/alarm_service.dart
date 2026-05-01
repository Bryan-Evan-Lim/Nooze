// lib/services/alarm_service.dart
//
// How this fires reliably when the phone is off / screen is off:
//
//  • AndroidScheduleMode.exactAllowWhileIdle — tells Android this is an
//    alarm-clock-type notification that MUST fire on time, even in Doze mode.
//    This is the same mode used by Google Clock and every alarm app.
//
//  • AndroidNotificationCategory.alarm — grants the notification the highest
//    system priority, bypasses DND, and shows on the lock screen.
//
//  • fullScreenIntent: true — wakes the screen and launches a full-screen UI
//    even when the device is locked.
//
//  • ongoing: true + autoCancel: false — cannot be dismissed by swiping,
//    stays until the user completes the task.
//
//  • ScheduledNotificationBootReceiver (in AndroidManifest) — automatically
//    reschedules all pending alarms after a device reboot.
//
//  • RawResourceAndroidNotificationSound — plays the alarm sound through the
//    notification channel, which works even when the app is not running.
//
// ⚠️  ONE REQUIRED MANUAL STEP FOR THE USER:
//    On MIUI / EMUI / OneUI devices with aggressive battery killers,
//    the user must go to:
//    Settings → Apps → Nooze → Battery → "Unrestricted" or "No restrictions"
//    and disable "Optimise battery usage" for Nooze.
//    This is standard for ALL Android alarm apps (including Google Clock).

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import '../models/alarm.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse response) {
  debugPrint('[Nooze] BG tap: ${response.payload}');
}

class AlarmService {
  static final AlarmService _instance = AlarmService._internal();
  factory AlarmService() => _instance;
  AlarmService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  // ── Init ────────────────────────────────────────────────────────

  Future<void> initialize() async {
    if (_initialized) return;

    tz.initializeTimeZones();
    _setLocalTimezone();

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
      onDidReceiveNotificationResponse: _onResponse,
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    if (Platform.isAndroid) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await android?.requestNotificationsPermission();
      await android?.requestExactAlarmsPermission();
    }

    _initialized = true;
    debugPrint('[Nooze] AlarmService initialized');
  }

  void _setLocalTimezone() {
    try {
      final tzName = DateTime.now().timeZoneName;
      final locations = tz.timeZoneDatabase.locations;
      if (locations.containsKey(tzName)) {
        tz.setLocalLocation(tz.getLocation(tzName));
        debugPrint('[Nooze] TZ set to: $tzName');
        return;
      }
      // Fallback: match by UTC offset
      final offsetMs = DateTime.now().timeZoneOffset.inMilliseconds;
      for (final entry in locations.entries) {
        final loc = entry.value;
        if (loc.zones.isNotEmpty && loc.zones.last.offset == offsetMs) {
          tz.setLocalLocation(loc);
          debugPrint('[Nooze] TZ fallback: ${entry.key}');
          return;
        }
      }
    } catch (e) {
      debugPrint('[Nooze] TZ error: $e');
    }
  }

  void _onResponse(NotificationResponse r) {
    final id = int.tryParse(r.payload ?? '');
    if (id != null) {
      navigatorKey.currentState?.pushNamed('/ringing', arguments: id);
    }
  }

  // ── Schedule ────────────────────────────────────────────────────

  Future<void> scheduleAlarm(Alarm alarm) async {
    await initialize();
    if (alarm.id == null || !alarm.isEnabled) return;

    final now = tz.TZDateTime.now(tz.local);
    final scheduled = _nextDate(alarm, now);

    // Store label for any background use
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'alarm_label_${alarm.id}',
      alarm.label.isNotEmpty ? alarm.label : 'Nooze Alarm',
    );

    final vibPattern = Int64List.fromList([
      0,
      800,
      300,
      800,
      300,
      800,
      300,
      800,
    ]);

    final androidDetails = AndroidNotificationDetails(
      'nooze_alarm_channel',
      'Nooze Alarms',
      channelDescription: 'Mandatory wake-up alarm',
      importance: Importance.max,
      priority: Priority.max,
      // ↓ Wakes screen and shows over lock screen
      fullScreenIntent: true,
      // ↓ Grants alarm-clock privileges: bypasses DND, fires in Doze
      category: AndroidNotificationCategory.alarm,
      // ↓ Custom sound from res/raw/alarm_sound.mp3
      sound: const RawResourceAndroidNotificationSound('alarm_sound'),
      playSound: true,
      enableVibration: true,
      vibrationPattern: vibPattern,
      // ↓ Cannot be swiped away — must open app to dismiss
      ongoing: true,
      autoCancel: false,
      // ↓ Show on lock screen
      visibility: NotificationVisibility.public,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      sound: 'alarm_sound.mp3',
      interruptionLevel: InterruptionLevel.timeSensitive,
    );

    await _plugin.zonedSchedule(
      alarm.id!,
      alarm.label.isNotEmpty ? alarm.label : 'Nooze Alarm',
      'Tap to complete your task and dismiss ⚡',
      scheduled,
      NotificationDetails(android: androidDetails, iOS: iosDetails),
      // ↓ THE KEY: fires exactly on time even in Doze/idle/battery-saver mode
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: '${alarm.id}',
    );

    debugPrint(
      '[Nooze] ✅ Alarm ${alarm.id} scheduled for $scheduled (${_until(scheduled)})',
    );
  }

  // ── Cancel ──────────────────────────────────────────────────────

  Future<void> cancelAlarm(int id) async {
    await initialize();
    await _plugin.cancel(id);
    debugPrint('[Nooze] Alarm $id cancelled');
  }

  // ── Reschedule repeating ────────────────────────────────────────

  Future<void> rescheduleIfRepeating(Alarm alarm) async {
    if (alarm.repeatDays.any((d) => d)) await scheduleAlarm(alarm);
  }

  // ── Cold-start detection ────────────────────────────────────────

  Future<int?> getLaunchAlarmId() async {
    await initialize();
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp == true) {
      return int.tryParse(details!.notificationResponse?.payload ?? '');
    }
    return null;
  }

  // ── Next fire date ──────────────────────────────────────────────

  tz.TZDateTime _nextDate(Alarm alarm, tz.TZDateTime from) {
    var c = tz.TZDateTime(
      tz.local,
      from.year,
      from.month,
      from.day,
      alarm.hour,
      alarm.minute,
      0,
    );
    if (!c.isAfter(from)) c = c.add(const Duration(days: 1));
    if (alarm.repeatDays.any((d) => d)) {
      for (int i = 0; i < 7; i++) {
        if (alarm.repeatDays[(c.weekday - 1) % 7]) break;
        c = c.add(const Duration(days: 1));
      }
    }
    return c;
  }

  String _until(tz.TZDateTime s) {
    final d = s.difference(tz.TZDateTime.now(tz.local));
    if (d.inSeconds < 60) return '${d.inSeconds}s';
    if (d.inMinutes < 60) return '${d.inMinutes}m';
    return '${d.inHours}h ${d.inMinutes % 60}m';
  }
}
