import '../care_assist/care_assist_screen.dart';
import '../medicine_scanner/medicine_scanner_screen.dart';
import '../injury_scanner/injury_scanner_screen.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/services/appointment_service.dart';
import '../../core/services/preferences_service.dart';
import '../../core/services/report_service.dart';
import '../ai_assistant/ai_assistant_screen.dart';
import '../appointments/add_appointment_screen.dart';
import '../appointments/appointments_screen.dart';
import '../profile/profile_screen.dart';
import '../reports/reports_screen.dart';
import '../reports/upload_screen.dart';
import '../share/share_screen.dart';
import '../services/health_services_screen.dart';
import '../settings/settings_screen.dart';
import '../notifications/notification_center_screen.dart';

class HomeScreen extends StatelessWidget {
  HomeScreen({super.key});

  final ReportService _reportService = ReportService();
  final AppointmentService _appointmentService = AppointmentService();

  void _open(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  DateTime? _date(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Date not available';

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));

    if (parts.isEmpty || parts.first.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();

    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  bool _isParsed(Map<String, dynamic> data) {
    final ocrStatus = (data['ocrStatus'] ?? '').toString().toLowerCase();
    final extractedText = (data['extractedText'] ?? '').toString().trim();

    return (ocrStatus == 'success' && extractedText.isNotEmpty) ||
        data['isParsed'] == true ||
        data['parsedAt'] != null ||
        data['parsedData'] != null ||
        data['extractedData'] != null ||
        (data['status'] ?? '').toString().toLowerCase() == 'parsed';
  }

  bool _isNormal(Map<String, dynamic> data) {
    final status =
        (data['resultStatus'] ??
                data['classificationStatus'] ??
                data['healthStatus'] ??
                '')
            .toString()
            .toLowerCase();

    return data['isAbnormal'] == false ||
        data['hasAbnormalValues'] == false ||
        status == 'normal';
  }

  bool _needsAttention(Map<String, dynamic> data) {
    final status =
        (data['resultStatus'] ??
                data['classificationStatus'] ??
                data['healthStatus'] ??
                '')
            .toString()
            .toLowerCase();

    return data['isAbnormal'] == true ||
        data['hasAbnormalValues'] == true ||
        status == 'abnormal' ||
        status == 'attention';
  }

  Widget _buildCareAssistHero(BuildContext context) {
    final prefs = PreferencesService.instance;
    final lang = prefs.language;
    return Material(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          _open(context, const CareAssistScreen());
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                height: 46,
                width: 46,
                decoration: BoxDecoration(
                  color: AppColors.teal.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.psychology_rounded,
                  color: AppColors.teal,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.get(lang, 'ai_assistant'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'AI Clinical Decision Support & Care Insights',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.muted,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final prefs = PreferencesService.instance;
    final lang = prefs.language;

    if (user == null) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Center(
          child: Text(
            'Please sign in to continue.',
            style: TextStyle(fontSize: 16, color: Theme.of(context).colorScheme.onSurface),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .snapshots(),
          builder: (context, profileSnapshot) {
            final root = profileSnapshot.data?.data() ?? {};
            final nested = root['profile'];
            final profile = nested is Map
                ? Map<String, dynamic>.from(nested)
                : root;

            final name =
                (profile['name'] ??
                        root['name'] ??
                        user.displayName ??
                        user.email?.split('@').first ??
                        'User')
                    .toString();

            final bloodGroup = (profile['bloodGroup'] ?? root['bloodGroup'] ?? 'Not added').toString();
            final emergencyContact = (profile['emergencyContact'] ?? root['emergencyContact'] ?? '').toString();
            final city = (profile['city'] ?? root['city'] ?? '').toString();
            final allergies = (profile['allergies'] ?? root['allergies'] ?? '').toString();

            return Column(
              children: [
                _buildAppleHeader(context, name, lang),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
                    physics: const BouncingScrollPhysics(),
                    children: [
                      _buildAppleProfileCard(context, name),
                      const SizedBox(height: 20),

                      _buildSectionTitle(AppStrings.get(lang, 'health_summary')),
                      const SizedBox(height: 10),
                      _buildAppleStatsGrid(context),
                      const SizedBox(height: 24),

                      _buildAppleUploadHero(context, lang),
                      const SizedBox(height: 14),

                      _buildAppleVaultTile(context, lang),
                      const SizedBox(height: 24),

                      _buildSectionTitle(AppStrings.get(lang, 'health_services')),
                      const SizedBox(height: 10),
                      _buildAppleServicesHero(context, lang),
                      const SizedBox(height: 16),

                      _buildCareAssistHero(context),
                      const SizedBox(height: 24),

                      _buildSectionTitle(AppStrings.get(lang, 'tools')),
                      const SizedBox(height: 10),
                      _buildAppleQuickActions(context, lang),
                      const SizedBox(height: 24),

                      _buildSectionHeaderWithLink(
                        AppStrings.get(lang, 'upcoming'),
                        'View All',
                        () => _open(context, const AppointmentsScreen()),
                      ),
                      const SizedBox(height: 10),
                      _buildAppleAppointmentCard(context),
                      const SizedBox(height: 24),

                      _sectionHeaderWithLink(
                        AppStrings.get(lang, 'recent_records'),
                        'See All',
                        () => _open(context, const ReportsScreen()),
                      ),
                      const SizedBox(height: 10),
                      _buildAppleRecentReports(context),
                      const SizedBox(height: 24),

                      _buildSectionTitle(AppStrings.get(lang, 'medical_id')),
                      const SizedBox(height: 10),
                      _buildProfessionalEmergencyCard(
                        name: name,
                        bloodGroup: bloodGroup,
                        emergencyContact: emergencyContact,
                        city: city,
                        allergies: allergies,
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // APPLE HEALTH LARGE HEADER
  Widget _buildAppleHeader(BuildContext context, String name, String lang) {
    final now = DateTime.now();
    const months = [
      'JANUARY',
      'FEBRUARY',
      'MARCH',
      'APRIL',
      'MAY',
      'JUNE',
      'JULY',
      'AUGUST',
      'SEPTEMBER',
      'OCTOBER',
      'NOVEMBER',
      'DECEMBER',
    ];
    final dateStr = '${months[now.month - 1]} ${now.day}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dateStr,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  AppStrings.get(lang, 'summary'),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.8,
                  ),
                ),
              ],
            ),
          ),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(FirebaseAuth.instance.currentUser!.uid)
                .collection('notifications')
                .where('read', isEqualTo: false)
                .snapshots(),
            builder: (context, snapshot) {
              final count = snapshot.data?.docs.length ?? 0;
              return IconButton(
                tooltip: count > 0 ? '$count unread notifications' : 'Notifications',
                onPressed: () => _open(context, const NotificationCenterScreen()),
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      height: 42,
                      width: 42,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Theme.of(context).cardColor,
                        border: Border.all(color: AppColors.border),
                      ),
                      alignment: Alignment.center,
                      child: Icon(Icons.notifications_none_rounded, color: Theme.of(context).colorScheme.onSurface, size: 20),
                    ),
                    if (count > 0)
                      Positioned(
                        right: -4,
                        top: -4,
                        child: Container(
                          constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                          alignment: Alignment.center,
                          child: Text(count > 99 ? '99+' : '$count', style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(width: 2),
          IconButton(
            tooltip: 'Settings',
            onPressed: () => _open(context, const SettingsScreen()),
            icon: Container(
              height: 42,
              width: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Theme.of(context).cardColor,
                border: Border.all(color: AppColors.border),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0A000000),
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Icon(
                Icons.settings_outlined,
                color: Theme.of(context).colorScheme.onSurface,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: () => _open(context, const ProfileScreen()),
            borderRadius: BorderRadius.circular(30),
            child: Container(
              height: 42,
              width: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.teal,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.teal.withValues(alpha: 0.25),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(
                _initials(name),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppleProfileCard(BuildContext context, String name) {
    return InkWell(
      onTap: () => _open(context, const ProfileScreen()),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 16,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              height: 52,
              width: 52,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.pale,
              ),
              alignment: Alignment.center,
              child: Text(
                _initials(name),
                style: const TextStyle(
                  color: AppColors.teal,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Personal Health Vault & ID',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.muted,
              size: 24,
            ),
          ],
        ),
      ),
    );
  }

  // APPLE HEALTH METRIC STATS
  Widget _buildAppleStatsGrid(BuildContext context) {
    return StreamBuilder(
      stream: _reportService.getReports(),
      builder: (context, reportSnapshot) {
        final reports = reportSnapshot.data?.docs ?? [];
        final total = reports.length;
        final parsed = reports.where((doc) => _isParsed(doc.data())).length;

        return GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.4,
          children: [
            _appleMetricTile(
              context,
              title: AppStrings.get(PreferencesService.instance.language, 'total_records'),
              value: '$total',
              unit: 'documents',
              icon: Icons.folder_copy_rounded,
              iconColor: AppColors.teal,
            ),
            _appleMetricTile(
              context,
              title: AppStrings.get(PreferencesService.instance.language, 'ocr_processed'),
              value: '$parsed',
              unit: 'analyzed',
              icon: Icons.document_scanner_rounded,
              iconColor: AppColors.darkTeal,
            ),
          ],
        );
      },
    );
  }
  Widget _appleMetricTile(
    BuildContext context, {
    required String title,
    required String value,
    required String unit,
    required IconData icon,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(icon, color: iconColor, size: 20),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  unit,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAppleUploadHero(BuildContext context, String lang) {
    return Material(
      color: AppColors.teal,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: () => _open(context, const UploadScreen()),
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: AppColors.teal.withValues(alpha: 0.25),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                height: 52,
                width: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.cloud_upload_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.get(lang, 'upload_report'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppStrings.get(lang, 'upload_subtitle'),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: Colors.white,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppleVaultTile(BuildContext context, String lang) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 14,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: ListTile(
        onTap: () => _open(context, const ReportsScreen()),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 6,
        ),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.pale,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.folder_rounded,
            color: AppColors.teal,
            size: 24,
          ),
        ),
        title: Text(
          AppStrings.get(lang, 'vault_library'),
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        subtitle: Text(
          AppStrings.get(lang, 'vault_subtitle'),
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 13,
          ),
        ),
        trailing: const Icon(
          Icons.chevron_right_rounded,
          color: AppColors.muted,
          size: 24,
        ),
      ),
    );
  }

  Widget _buildAppleServicesHero(BuildContext context, String lang) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 14,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: ListTile(
        onTap: () => _open(context, const HealthServicesScreen()),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.pale,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.health_and_safety_rounded,
            color: AppColors.teal,
            size: 26,
          ),
        ),
        title: Text(
          AppStrings.get(lang, 'health_services'),
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        subtitle: Text(
          AppStrings.get(lang, 'health_services_sub'),
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        trailing: const Icon(
          Icons.chevron_right_rounded,
          color: AppColors.muted,
          size: 24,
        ),
      ),
    );
  }

  Widget _buildAppleQuickActions(BuildContext context, String lang) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.35,
      children: [
        _appleActionCard(
          context,
          icon: Icons.local_hospital_rounded,
          title: AppStrings.get(lang, 'nearby_hospitals'),
          subtitle: 'OpenStreetMap finder',
          onTap: () => _open(context, const HealthServicesScreen()),
        ),
        _appleActionCard(
          context,
          icon: Icons.auto_awesome_rounded,
          title: AppStrings.get(lang, 'ai_assistant'),
          subtitle: 'Analyze lab results',
          onTap: () => _open(context, const AIAssistantScreen()),
        ),
        _appleActionCard(
          context,
          icon: Icons.medication_rounded,
          title: AppStrings.get(lang, 'medicine_reminders'),
          subtitle: 'Daily notifications',
          onTap: () => _open(context, const HealthServicesScreen()),
        ),
        _appleActionCard(
          context,
          icon: Icons.document_scanner_rounded,
          title: 'Medicine Scanner',
          subtitle: 'Read medicine labels',
          onTap: () => _open(context, const MedicineScannerScreen()),
        ),
        _appleActionCard(
          context,
          icon: Icons.health_and_safety_rounded,
          title: 'Smart Injury Scanner',
          subtitle: 'Visual injury monitoring',
          onTap: () => _open(context, const InjuryScannerScreen()),
        ),
        _appleActionCard(
          context,
          icon: Icons.calendar_month_rounded,
          title: AppStrings.get(lang, 'appointments'),
          subtitle: 'Doctor consultations',
          onTap: () => _open(context, const AppointmentsScreen()),
        ),
        _appleActionCard(
          context,
          icon: Icons.qr_code_2_rounded,
          title: 'Share Health Records',
          subtitle: 'Emergency QR access',
          onTap: () => _open(context, const ShareScreen()),
        ),
      ],
    );
  }

  Widget _appleActionCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 14,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  height: 42,
                  width: 42,
                  decoration: BoxDecoration(
                    color: AppColors.pale,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: AppColors.teal, size: 22),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: AppColors.muted,
        fontSize: 12,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.8,
      ),
    );
  }

  Widget _buildSectionHeaderWithLink(
    String title,
    String linkText,
    VoidCallback onTap,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
          ),
        ),
        GestureDetector(
          onTap: onTap,
          child: Text(
            linkText,
            style: const TextStyle(
              color: AppColors.teal,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionHeaderWithLink(
    String title,
    String linkText,
    VoidCallback onTap,
  ) {
    return _buildSectionHeaderWithLink(title, linkText, onTap);
  }

  Widget _buildAppleAppointmentCard(BuildContext context) {
    return StreamBuilder(
      stream: _appointmentService.getAppointments(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _appleEmptyTile(
            context,
            Icons.cloud_off_rounded,
            'Appointments could not be loaded.',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return _appleLoadingTile(context);
        }

        final docs = snapshot.data?.docs ?? [];

        final upcoming = docs.where((doc) {
          final data = doc.data();
          final status = (data['status'] ?? 'Upcoming').toString().toLowerCase();
          final date = _date(data['dateTime']);

          return status == 'upcoming' && date != null && date.isAfter(DateTime.now());
        }).toList()
          ..sort((a, b) {
            return _date(a.data()['dateTime'])!
                .compareTo(_date(b.data()['dateTime'])!);
          });

        if (upcoming.isEmpty) {
          return _appleEmptyTile(
            context,
            Icons.calendar_month_rounded,
            'No upcoming doctor visits.',
            action: 'Book Visit',
            onTap: () => _open(context, const AddAppointmentScreen()),
          );
        }

        final data = upcoming.first.data();
        final date = _date(data['dateTime']);

        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A000000),
                blurRadius: 14,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              onTap: () => _open(context, const AppointmentsScreen()),
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      height: 52,
                      width: 52,
                      decoration: BoxDecoration(
                        color: AppColors.pale,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.medical_services_rounded,
                        color: AppColors.teal,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (data['doctorName'] ?? 'Doctor').toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            (data['specialty'] ?? 'Consultation').toString(),
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.pale,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${_formatDate(date)} • ${date == null ? '' : '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}'}',
                              style: const TextStyle(
                                color: AppColors.teal,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.muted,
                      size: 24,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAppleRecentReports(BuildContext context) {
    return StreamBuilder(
      stream: _reportService.getReports(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _appleEmptyTile(
            context,
            Icons.cloud_off_rounded,
            'Reports could not be loaded.',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return _appleLoadingTile(context);
        }

        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return _appleEmptyTile(
            context,
            Icons.description_outlined,
            'No reports saved yet. Upload your first medical report.',
            action: 'Upload',
            onTap: () => _open(context, const UploadScreen()),
          );
        }

        final recent = docs.take(3).toList();

        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A000000),
                blurRadius: 14,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            children: recent.asMap().entries.map((entry) {
              final idx = entry.key;
              final doc = entry.value;
              final data = doc.data();

              final fileName = (data['fileName'] ?? 'Medical report').toString().trim();
              final category = (data['category'] ?? 'General').toString().trim();
              final cleanFileName = RegExp(r'[A-Za-z]').allMatches(fileName).length >= 3
                  ? fileName.replaceAll(RegExp(r'[$]+'), '').trim()
                  : ' Report';
              
              final fileType = (data['fileType'] ?? '').toString().toLowerCase();
              final date = _date(data['createdAt']);

              final isPdf = fileType.contains('pdf') || fileName.toLowerCase().endsWith('.pdf');

              return Column(
                children: [
                  ListTile(
                    onTap: () => _open(context, const ReportsScreen()),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    leading: Container(
                      height: 44,
                      width: 44,
                      decoration: BoxDecoration(
                        color: isPdf ? const Color(0xFFFDEDEC) : AppColors.pale,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        isPdf ? Icons.picture_as_pdf_rounded : Icons.image_rounded,
                        color: isPdf ? const Color(0xFFD9534F) : AppColors.teal,
                        size: 24,
                      ),
                    ),
                    title: Text(
                      cleanFileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    subtitle: Text(
                      '$category • ${_formatDate(date)}',
                      style: const TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.muted,
                      size: 22,
                    ),
                  ),
                  if (idx < recent.length - 1)
                    const Divider(height: 1, indent: 70, color: AppColors.border),
                ],
              );
            }).toList(),
          ),
        );
      },
    );
  }

  // PROFESSIONALLY REDESIGNED EMERGENCY MEDICAL ID CARD
  Widget _buildProfessionalEmergencyCard({
    required String name,
    required String bloodGroup,
    required String emergencyContact,
    required String city,
    required String allergies,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFFEE2E2), width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.local_hospital_rounded,
                  color: AppColors.red,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'EMERGENCY MEDICAL ID',
                style: TextStyle(
                  color: AppColors.red,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  bloodGroup == 'Not added' ? 'Blood Group?' : bloodGroup,
                  style: const TextStyle(
                    color: AppColors.red,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            name,
            style: const TextStyle(
              color: AppColors.dark,
              fontSize: 20,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 14),
          const Divider(color: AppColors.border, height: 1),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _emergencyCell(
                  'KNOWN ALLERGIES',
                  allergies.isEmpty ? 'None recorded' : allergies,
                  Icons.warning_amber_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _emergencyCell(
                  'EMERGENCY CONTACT',
                  emergencyContact.isEmpty ? 'None recorded' : emergencyContact,
                  Icons.phone_in_talk_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _emergencyCell(
                  'CITY LOCATION',
                  city.isEmpty ? 'None recorded' : city,
                  Icons.location_city_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _emergencyCell(
                  'MEDICAL VAULT',
                  'Active & Secured',
                  Icons.verified_user_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _emergencyCell(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: AppColors.muted),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.dark,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _appleEmptyTile(
    BuildContext context,
    IconData icon,
    String message, {
    String? action,
    VoidCallback? onTap,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 14,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.teal, size: 24),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
          if (action != null && onTap != null)
            TextButton(
              onPressed: onTap,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.teal,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: Text(
                action,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _appleLoadingTile(BuildContext context) {
    return Container(
      height: 72,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Center(
        child: CircularProgressIndicator(
          color: AppColors.teal,
          strokeWidth: 2,
        ),
      ),
    );
  }
}








