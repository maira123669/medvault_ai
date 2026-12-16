import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PreferencesService extends ChangeNotifier {
  static final PreferencesService instance = PreferencesService._();
  PreferencesService._();

  static const String _keyLanguage = 'medvault_app_language';
  static const String _keyThemeMode = 'medvault_theme_mode';
  static const String _keyNotifications = 'medvault_notifications_enabled';
  static const String _keyAppointmentReminders = 'medvault_appointment_reminders_enabled';
  static const String _keyMedicineNotifications = 'medvault_medicine_notifications_enabled';

  String _language = 'english'; // 'english', 'urdu', 'roman_urdu'
  String _themeMode = 'system'; // 'light', 'dark', 'system'
  bool _notificationsEnabled = true;
  bool _appointmentRemindersEnabled = true;
  bool _medicineNotificationsEnabled = true;

  String get language => _language;
  String get themeMode => _themeMode;
  bool get notificationsEnabled => _notificationsEnabled;
  bool get appointmentRemindersEnabled => _appointmentRemindersEnabled;
  bool get medicineNotificationsEnabled => _medicineNotificationsEnabled;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _language = prefs.getString(_keyLanguage) ?? 'english';
    _themeMode = prefs.getString(_keyThemeMode) ?? 'system';
    _notificationsEnabled = prefs.getBool(_keyNotifications) ?? true;
    _appointmentRemindersEnabled = prefs.getBool(_keyAppointmentReminders) ?? true;
    _medicineNotificationsEnabled = prefs.getBool(_keyMedicineNotifications) ?? true;
    notifyListeners();
  }

  Future<void> setLanguage(String lang) async {
    if (_language == lang) return;
    _language = lang;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLanguage, lang);
    notifyListeners();
  }

  Future<void> setThemeMode(String mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyThemeMode, mode);
    notifyListeners();
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    if (_notificationsEnabled == enabled) return;
    _notificationsEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyNotifications, enabled);
    notifyListeners();
  }

  Future<void> setAppointmentRemindersEnabled(bool enabled) async {
    if (_appointmentRemindersEnabled == enabled) return;
    _appointmentRemindersEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyAppointmentReminders, enabled);
    notifyListeners();
  }

  Future<void> setMedicineNotificationsEnabled(bool enabled) async {
    if (_medicineNotificationsEnabled == enabled) return;
    _medicineNotificationsEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyMedicineNotifications, enabled);
    notifyListeners();
  }

  TextDirection get textDirection => _language == 'urdu' ? TextDirection.rtl : TextDirection.ltr;

  ThemeMode get flutterThemeMode {
    switch (_themeMode) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }
}
