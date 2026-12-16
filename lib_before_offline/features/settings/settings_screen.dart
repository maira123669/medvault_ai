import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/preferences_service.dart';
import '../../core/services/notification_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final AuthService _authService = AuthService();
  bool _isLoggingOut = false;

  void _showMessage(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        backgroundColor: error ? AppColors.red : AppColors.dark,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _logout() async {
    if (_isLoggingOut) return;
    final prefs = PreferencesService.instance;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(AppStrings.get(prefs.language, 'logout'), style: const TextStyle(color: AppColors.dark, fontWeight: FontWeight.bold)),
        content: const Text('Are you sure you want to log out of your MedVault AI account?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppStrings.get(prefs.language, 'cancel'), style: const TextStyle(color: AppColors.muted)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(AppStrings.get(prefs.language, 'logout')),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isLoggingOut = true);
    try {
      await _authService.logout();
    } catch (e) {
      _showMessage('Unable to log out. Please try again.', error: true);
      if (mounted) setState(() => _isLoggingOut = false);
    }
  }

  void _showLanguageDialog() {
    final prefs = PreferencesService.instance;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppStrings.get(prefs.language, 'select_language'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.dark)),
                const SizedBox(height: 16),
                _languageTile('English', 'english'),
                _languageTile('Urdu (Ø§Ø±Ø¯Ùˆ)', 'urdu'),
                _languageTile('Roman Urdu', 'roman_urdu'),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _languageTile(String label, String value) {
    final prefs = PreferencesService.instance;
    final selected = prefs.language == value;
    return ListTile(
      onTap: () {
        prefs.setLanguage(value);
        Navigator.pop(context);
        setState(() {});
      },
      title: Text(label, style: TextStyle(fontWeight: selected ? FontWeight.bold : FontWeight.w600, color: selected ? AppColors.teal : AppColors.dark)),
      trailing: selected ? const Icon(Icons.check_circle_rounded, color: AppColors.teal) : null,
    );
  }

  void _showThemeDialog() {
    final prefs = PreferencesService.instance;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppStrings.get(prefs.language, 'select_appearance'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.dark)),
                const SizedBox(height: 16),
                _themeTile(AppStrings.get(prefs.language, 'light_theme'), 'light'),
                _themeTile(AppStrings.get(prefs.language, 'dark_theme'), 'dark'),
                _themeTile(AppStrings.get(prefs.language, 'system_default'), 'system'),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _themeTile(String label, String value) {
    final prefs = PreferencesService.instance;
    final selected = prefs.themeMode == value;
    return ListTile(
      onTap: () {
        prefs.setThemeMode(value);
        Navigator.pop(context);
        setState(() {});
      },
      title: Text(label, style: TextStyle(fontWeight: selected ? FontWeight.bold : FontWeight.w600, color: selected ? AppColors.teal : AppColors.dark)),
      trailing: selected ? const Icon(Icons.check_circle_rounded, color: AppColors.teal) : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final prefs = PreferencesService.instance;
    final lang = prefs.language;

    return Directionality(
      textDirection: prefs.textDirection,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: Theme.of(context).appBarTheme.backgroundColor ?? Colors.white,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          title: Text(
            AppStrings.get(lang, 'settings'),
            style: TextStyle(color: Theme.of(context).appBarTheme.foregroundColor ?? AppColors.dark, fontSize: 21, fontWeight: FontWeight.w900),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
          children: [
            Text(AppStrings.get(lang, 'preferences'), style: const TextStyle(color: AppColors.muted, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
                boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 14, offset: Offset(0, 3))],
              ),
              child: Column(
                children: [
                  ListTile(
                    onTap: _showLanguageDialog,
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: AppColors.pale, borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.language_rounded, color: AppColors.teal, size: 22),
                    ),
                    title: Text(AppStrings.get(lang, 'language'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Theme.of(context).colorScheme.onSurface)),
                    subtitle: Text(
                      prefs.language == 'urdu' ? 'Urdu (Ø§Ø±Ø¯Ùˆ)' : (prefs.language == 'roman_urdu' ? 'Roman Urdu' : 'English'),
                      style: const TextStyle(color: AppColors.muted, fontSize: 13),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
                  ),
                  const Divider(height: 1, indent: 60),
                  ListTile(
                    onTap: _showThemeDialog,
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: AppColors.pale, borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.palette_outlined, color: AppColors.teal, size: 22),
                    ),
                    title: Text(AppStrings.get(lang, 'appearance'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Theme.of(context).colorScheme.onSurface)),
                    subtitle: Text(
                      prefs.themeMode == 'dark' ? AppStrings.get(lang, 'dark_theme') : (prefs.themeMode == 'light' ? AppStrings.get(lang, 'light_theme') : AppStrings.get(lang, 'system_default')),
                      style: const TextStyle(color: AppColors.muted, fontSize: 13),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
                  ),
                  const Divider(height: 1, indent: 60),
                  SwitchListTile(
                    secondary: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: AppColors.pale, borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.notifications_outlined, color: AppColors.teal, size: 22),
                    ),
                    title: Text(AppStrings.get(lang, 'notifications'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Theme.of(context).colorScheme.onSurface)),
                    subtitle: const Text('Enable medicine reminders & alerts', style: TextStyle(color: AppColors.muted, fontSize: 13)),
                    value: prefs.notificationsEnabled,
                    activeColor: AppColors.teal,
                    onChanged: (val) async {
                      await prefs.setNotificationsEnabled(val);
                      if (!val) {
                        await NotificationService.cancelAllReminders();
                      }
                      setState(() {});
                    },
                  ),
                  const Divider(height: 1, indent: 60),
                  SwitchListTile(
                    secondary: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: AppColors.pale, borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.calendar_month_rounded, color: AppColors.teal, size: 22),
                    ),
                    title: Text('Appointment Reminders', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Theme.of(context).colorScheme.onSurface)),
                    subtitle: const Text('Remind me about scheduled appointments', style: TextStyle(color: AppColors.muted, fontSize: 13)),
                    value: prefs.appointmentRemindersEnabled,
                    activeColor: AppColors.teal,
                    onChanged: prefs.notificationsEnabled ? (val) async {
                      await prefs.setAppointmentRemindersEnabled(val);
                      if (!val) await NotificationService.cancelAppointmentReminders();
                      if (mounted) setState(() {});
                    } : null,
                  ),
                  const Divider(height: 1, indent: 60),
                  SwitchListTile(
                    secondary: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: AppColors.pale, borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.medication_outlined, color: AppColors.teal, size: 22),
                    ),
                    title: Text('Medicine Reminders', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Theme.of(context).colorScheme.onSurface)),
                    subtitle: const Text('Receive scheduled medicine dose alerts', style: TextStyle(color: AppColors.muted, fontSize: 13)),
                    value: prefs.medicineNotificationsEnabled,
                    activeColor: AppColors.teal,
                    onChanged: prefs.notificationsEnabled ? (val) async {
                      await prefs.setMedicineNotificationsEnabled(val);
                      if (!val) await NotificationService.cancelMedicineReminders();
                      if (mounted) setState(() {});
                    } : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            Text(AppStrings.get(lang, 'security_privacy'), style: const TextStyle(color: AppColors.muted, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
                boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 14, offset: Offset(0, 3))],
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: AppColors.pale, borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.security_rounded, color: AppColors.teal, size: 22),
                    ),
                    title: Text(AppStrings.get(lang, 'data_encryption'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Theme.of(context).colorScheme.onSurface)),
                    subtitle: Text(AppStrings.get(lang, 'encryption_desc'), style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            Text(AppStrings.get(lang, 'about'), style: const TextStyle(color: AppColors.muted, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
                boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 14, offset: Offset(0, 3))],
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.info_outline_rounded, color: AppColors.teal, size: 22),
                    title: Text(AppStrings.get(lang, 'version'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Theme.of(context).colorScheme.onSurface)),
                    subtitle: const Text('1.0.0 (MedVault AI Clinical Edition)', style: TextStyle(color: AppColors.muted, fontSize: 13)),
                  ),
                  const Divider(height: 1, indent: 60),
                  ListTile(
                    leading: const Icon(Icons.medical_services_outlined, color: AppColors.teal, size: 22),
                    title: Text(AppStrings.get(lang, 'medical_disclaimer'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Theme.of(context).colorScheme.onSurface)),
                    subtitle: Text(AppStrings.get(lang, 'disclaimer_desc'), style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),

            SizedBox(
              height: 54,
              child: OutlinedButton.icon(
                onPressed: _isLoggingOut ? null : _logout,
                icon: _isLoggingOut
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.red))
                    : const Icon(Icons.logout_rounded, size: 20),
                label: Text(_isLoggingOut ? 'Logging out...' : AppStrings.get(lang, 'logout')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.red,
                  side: const BorderSide(color: AppColors.emergencyBorder, width: 1.3),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
