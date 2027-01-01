import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    // Plugin notifikasi ini digunakan pada Android, bukan Chrome.
    if (kIsWeb) return;

    tz.initializeTimeZones();

    final timezoneInfo = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(timezoneInfo.identifier));

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const settings = InitializationSettings(
      android: androidSettings,
    );

    await _notifications.initialize(settings: settings);

    final android = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await android?.requestNotificationsPermission();
  }

  static Future<void> jadwalkanPengingatAbsensi() async {
    if (kIsWeb) return;

    final now = tz.TZDateTime.now(tz.local);

    var jadwal = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      7,
      0,
    );

    if (!jadwal.isAfter(now)) {
      jadwal = jadwal.add(const Duration(days: 1));
    }

    await _notifications.zonedSchedule(
      id: 1,
      title: 'Pengingat Absensi PAUD',
      body: 'Jangan lupa mengisi absensi peserta didik hari ini.',
      scheduledDate: jadwal,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'raporpaud_channel',
          'Notifikasi RaporPAUD',
          channelDescription: 'Pengingat aktivitas RaporPAUD',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static Future<void> batalkanSemuaPengingat() async {
    if (kIsWeb) return;
    await _notifications.cancelAll();
  }

  static Future<void> showTestNotification() async {
    if (kIsWeb) return;

    await _notifications.show(
      id: 2,
      title: 'RaporPAUD',
      body: 'Notifikasi berhasil ditampilkan!',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'raporpaud_channel',
          'Notifikasi RaporPAUD',
          channelDescription: 'Pengingat aktivitas RaporPAUD',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
    );
  }
}