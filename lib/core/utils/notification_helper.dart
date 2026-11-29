import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../features/my_plant/domain/care_schedule.dart';

class NotificationHelper {
  NotificationHelper._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static const _channelId = 'care_reminders';
  static const _channelName = 'Pengingat Perawatan';
  static const _channelDesc =
      'Pengingat menyiram, memupuk, dan merawat tanaman';

  // Satu jadwal memakai blok 40 id: base .. base+39
  static const _idBlock = 40;
  static const _maxEveryXDaysOccurrences = 30;

  static bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;
  static bool get _isIOS => defaultTargetPlatform == TargetPlatform.iOS;
  static bool get _supported => !kIsWeb && (_isAndroid || _isIOS);

  static AndroidFlutterLocalNotificationsPlugin? get _androidImpl =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  // ==========================================================
  // PREFERENSI (diatur dari halaman Profile)
  // ==========================================================
  static const _kNotifPref = 'pref_notifications_enabled';
  static const _kAlarmPref = 'pref_care_alarm_enabled';

  static Future<bool> getNotificationsPref() async =>
      (await SharedPreferences.getInstance()).getBool(_kNotifPref) ?? true;

  static Future<void> setNotificationsPref(bool v) async {
    await (await SharedPreferences.getInstance()).setBool(_kNotifPref, v);
  }

  static Future<bool> getAlarmPref() async =>
      (await SharedPreferences.getInstance()).getBool(_kAlarmPref) ?? true;

  static Future<void> setAlarmPref(bool v) async {
    await (await SharedPreferences.getInstance()).setBool(_kAlarmPref, v);
  }

  /// true bila pengingat boleh dijadwalkan (izin sistem + 2 switch aktif)
  static Future<bool> remindersActive() async =>
      await areEnabled() &&
      await getNotificationsPref() &&
      await getAlarmPref();

  // ==========================================================
  // INIT (panggil sekali di main())
  // ==========================================================
  static Future<void> init() async {
    if (_initialized || !_supported) return;

    tzdata.initializeTimeZones();
    try {
      final name = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(name));
    } catch (e) {
      debugPrint('⚠️ Timezone gagal dibaca, fallback Asia/Jakarta: $e');
      tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
    }

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _plugin.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
    );

    await _androidImpl?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: _channelDesc,
        importance: Importance.max,
      ),
    );

    _initialized = true;
  }

  // ==========================================================
  // IZIN
  // ==========================================================
  static Future<bool> requestPermissions() async {
    if (!_supported) return false;
    await init();

    if (_isAndroid) {
      final granted =
          await _androidImpl?.requestNotificationsPermission() ?? false;
      if (granted) {
        final canExact =
            await _androidImpl?.canScheduleExactNotifications() ?? false;
        if (!canExact) await _androidImpl?.requestExactAlarmsPermission();
      }
      return granted;
    }

    if (_isIOS) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                  IOSFlutterLocalNotificationsPlugin>()
              ?.requestPermissions(alert: true, badge: true, sound: true) ??
          false;
    }
    return false;
  }

  static Future<bool> areEnabled() async {
    if (!_supported) return false;
    await init();
    if (_isAndroid) {
      return await _androidImpl?.areNotificationsEnabled() ?? false;
    }
    final perms = await _plugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.checkPermissions();
    return perms?.isEnabled ?? false;
  }

  // ==========================================================
  // JADWALKAN NOTIFIKASI DARI CareSchedule
  // ==========================================================
  static Future<void> scheduleCare({
    required String scheduleId,
    required String plantName,
    required CareSchedule schedule,
  }) async {
    if (!_supported) return;
    await init();
    await cancelSchedule(scheduleId); // hindari duplikat
    if (!await remindersActive()) return; // hormati switch di Profile

    final t = _parseTime(schedule.reminderTime);
    final base = _baseId(scheduleId);
    final now = tz.TZDateTime.now(tz.local);
    final mode = await _scheduleMode();

    final title =
        '${_emoji(schedule.activity)} ${schedule.activity} · $plantName';
    final body = schedule.notes.trim().isNotEmpty
        ? schedule.notes.trim()
        : 'Waktunya ${schedule.activity.toLowerCase()} untuk $plantName.';

    tz.TZDateTime at(DateTime d) =>
        tz.TZDateTime(tz.local, d.year, d.month, d.day, t.hour, t.minute);

    final start = schedule.startDate;

    switch (schedule.scheduleType) {
      case 'Once':
        final when = at(start);
        if (when.isAfter(now)) {
          await _zoned(base, title, body, when, mode, scheduleId);
        }
        break;

      case 'Daily':
        var first = at(start);
        if (!first.isAfter(now)) {
          first = at(now);
          if (!first.isAfter(now)) {
            first = tz.TZDateTime(
                tz.local, now.year, now.month, now.day + 1, t.hour, t.minute);
          }
        }
        await _zoned(base, title, body, first, mode, scheduleId,
            match: DateTimeComponents.time);
        break;

      case 'Custom':
        if (schedule.customType == 'Specific weekdays') {
          for (final wd in schedule.customWeekdays.toSet()) {
            if (wd < 1 || wd > 7) continue;
            var d = at(now);
            while (d.weekday != wd ||
                !d.isAfter(now) ||
                d.isBefore(at(start))) {
              d = tz.TZDateTime(
                  tz.local, d.year, d.month, d.day + 1, t.hour, t.minute);
            }
            await _zoned(base + wd, title, body, d, mode, scheduleId,
                match: DateTimeComponents.dayOfWeekAndTime);
          }
        } else {
          final interval =
              schedule.customInterval < 1 ? 1 : schedule.customInterval;
          final first = at(start);
          var k = 0;
          if (!first.isAfter(now)) {
            k = now.difference(first).inDays ~/ interval;
          }
          var scheduled = 0;
          while (scheduled < _maxEveryXDaysOccurrences) {
            final d = tz.TZDateTime(tz.local, start.year, start.month,
                start.day + k * interval, t.hour, t.minute);
            k++;
            if (!d.isAfter(now)) continue;
            await _zoned(base + scheduled, title, body, d, mode, scheduleId);
            scheduled++;
          }
        }
        break;
    }
  }

  static Future<void> _zoned(
    int id,
    String title,
    String body,
    tz.TZDateTime when,
    AndroidScheduleMode mode,
    String payload, {
    DateTimeComponents? match,
  }) async {
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      when,
      _details(),
      androidScheduleMode: mode,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime, // v17/v18
      matchDateTimeComponents: match,
      payload: payload,
    );
    debugPrint('🔔 Dijadwalkan id=$id @ $when ${match ?? ''}');
  }

  static NotificationDetails _details() => const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDesc,
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      );

  static Future<AndroidScheduleMode> _scheduleMode() async {
    if (!_isAndroid) return AndroidScheduleMode.exactAllowWhileIdle;
    final canExact =
        await _androidImpl?.canScheduleExactNotifications() ?? false;
    return canExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  // ==========================================================
  // BATALKAN
  // ==========================================================
  static Future<void> cancelSchedule(String scheduleId) async {
    if (!_supported) return;
    await init();
    final base = _baseId(scheduleId);
    for (var i = 0; i < _idBlock; i++) {
      await _plugin.cancel(base + i);
    }
  }

  static Future<void> cancelAll() async {
    if (!_supported) return;
    await init();
    await _plugin.cancelAll();
  }

  // ==========================================================
  // UJI COBA
  // ==========================================================
  static Future<void> scheduleTest({int seconds = 30}) async {
    if (!_supported) return;
    await init();
    final when = tz.TZDateTime.now(tz.local).add(Duration(seconds: seconds));
    await _zoned(
      999999999,
      '🌱 Tes AgriSense',
      'Notifikasi terjadwal berhasil bekerja!',
      when,
      await _scheduleMode(),
      'test',
    );
  }

  // ==========================================================
  // UTIL
  // ==========================================================
  static int _baseId(String s) {
    var h = 0x811C9DC5;
    for (final c in s.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0xFFFFFFFF;
    }
    return (h % 20000000) * 100;
  }

  static ({int hour, int minute}) _parseTime(String s) {
    final m = RegExp(r'(\d{1,2})[:.](\d{2})\s*([AaPp][Mm])?').firstMatch(s);
    if (m == null) return (hour: 8, minute: 0);
    var h = int.parse(m.group(1)!);
    final min = int.parse(m.group(2)!);
    final ap = m.group(3)?.toUpperCase();
    if (ap == 'PM' && h < 12) h += 12;
    if (ap == 'AM' && h == 12) h = 0;
    return (hour: h.clamp(0, 23), minute: min.clamp(0, 59));
  }

  static String _emoji(String activity) {
    switch (activity) {
      case 'Watering':
        return '💧';
      case 'Fertilizing':
        return '🌿';
      case 'Pruning':
        return '✂️';
      default:
        return '👀';
    }
  }
}