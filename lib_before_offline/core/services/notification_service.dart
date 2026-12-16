import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'preferences_service.dart';

class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;

  static Future<void> initialize() async {
    if (_initialized) return;

    try {
      tz_data.initializeTimeZones();

      try {
        tz.setLocalLocation(tz.getLocation('Asia/Karachi'));
      } catch (_) {
        tz.setLocalLocation(tz.getLocation('UTC'));
      }

      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const settings = InitializationSettings(
        android: androidSettings,
      );

      await _plugin.initialize(settings: settings);
      _initialized = true;
    } catch (e) {
      debugPrint('Notification initialization failed: $e');
      _initialized = false;
    }
  }

  static Future<bool> requestPermission() async {
    if (!PreferencesService.instance.notificationsEnabled) {
      return false;
    }

    await initialize();

    if (!_initialized) return false;

    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

      return await android?.requestNotificationsPermission() ?? false;
    } catch (e) {
      debugPrint('Notification permission error: $e');
      return false;
    }
  }

  static Future<bool> scheduleDailyReminder({
    required int id,
    required String medicineName,
    required String instructions,
    required int hour,
    required int minute,
  }) async {
    final prefs = PreferencesService.instance;
    if (!prefs.notificationsEnabled || !prefs.medicineNotificationsEnabled) {
      await cancelReminder(id);
      return false;
    }

    try {
      await initialize();

      if (!_initialized) return false;

      if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
        debugPrint('Invalid reminder time: $hour:$minute');
        return false;
      }

      final now = tz.TZDateTime.now(tz.local);

      var scheduled = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        hour,
        minute,
      );

      if (!scheduled.isAfter(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }

      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'medicine_reminders',
          'Medicine Reminders',
          channelDescription: 'Scheduled daily medicine reminders',
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      );

      await _plugin.zonedSchedule(
        id: id,
        title: 'Medicine Reminder: $medicineName',
        body: instructions.isEmpty
            ? 'You have a scheduled medicine reminder.'
            : instructions,
        scheduledDate: scheduled,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );

      debugPrint(
        'Reminder scheduled successfully: $medicineName at $hour:$minute',
      );

      return true;
    } catch (e) {
      debugPrint('Error scheduling daily reminder: $e');
      return false;
    }
  }

  static Future<bool> scheduleAppointmentReminder({
    required int id,
    required String doctorName,
    required String specialty,
    required DateTime appointmentTime,
  }) async {
    final prefs = PreferencesService.instance;
    if (!prefs.notificationsEnabled || !prefs.appointmentRemindersEnabled) {
      await cancelReminder(id);
      return false;
    }

    try {
      await initialize();
      if (!_initialized) return false;

      final tzAppointment = tz.TZDateTime.from(appointmentTime, tz.local);
      final now = tz.TZDateTime.now(tz.local);

      if (!tzAppointment.isAfter(now)) return false;

      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'appointment_reminders',
          'Appointment Reminders',
          channelDescription: 'Scheduled doctor appointment reminders',
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      );

      await _plugin.zonedSchedule(
        id: id,
        title: 'Appointment: Dr. $doctorName',
        body: 'Upcoming consultation ($specialty) scheduled at ${appointmentTime.hour}:${appointmentTime.minute.toString().padLeft(2, '0')}',
        scheduledDate: tzAppointment,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );

      return true;
    } catch (e) {
      debugPrint('Error scheduling appointment reminder: $e');
      return false;
    }
  }

  static Future<void> cancelReminder(int id) async {
    try {
      await _plugin.cancel(id: id);
    } catch (e) {
      debugPrint('Error cancelling reminder: $e');
    }
  }

  static Future<void> cancelMedicineReminders() async {
    try {
      final pending = await _plugin.pendingNotificationRequests();
      for (final request in pending) {
        if (request.title?.startsWith('Medicine Reminder:') ?? false) {
          await _plugin.cancel(id: request.id);
        }
      }
    } catch (e) {
      debugPrint('Error cancelling medicine reminders: $e');
    }
  }

  static Future<void> cancelAppointmentReminders() async {
    try {
      final pending = await _plugin.pendingNotificationRequests();
      for (final request in pending) {
        if (request.title?.startsWith('Appointment:') ?? false) {
          await _plugin.cancel(id: request.id);
        }
      }
    } catch (e) {
      debugPrint('Error cancelling appointment reminders: $e');
    }
  }
  static Future<void> cancelAllReminders() async {
    try {
      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('Error cancelling all reminders: $e');
    }
  }
}

