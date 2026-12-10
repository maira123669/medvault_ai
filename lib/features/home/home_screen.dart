
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/appointment_service.dart';
import '../../core/services/report_service.dart';
import '../ai_assistant/ai_assistant_screen.dart';
import '../appointments/add_appointment_screen.dart';
import '../appointments/appointments_screen.dart';
import '../profile/profile_screen.dart';
import '../reports/reports_screen.dart';
import '../reports/upload_screen.dart';
import '../services/health_services_screen.dart';

class HomeScreen extends StatelessWidget {
  HomeScreen({super.key});

  final ReportService _reportService = ReportService();
  final AppointmentService _appointmentService = AppointmentService();

  void _open(BuildContext context, Widget screen) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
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
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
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
    final status = (data['status'] ?? '').toString().toLowerCase();

    return data['isParsed'] == true ||
        data['parsedAt'] != null ||
        data['parsedData'] != null ||
        data['extractedData'] != null ||
        status == 'parsed';
  }

  bool _isNormal(Map<String, dynamic> data) {
    final status = (data['resultStatus'] ??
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
    final status = (data['resultStatus'] ??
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

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text(
            'Please sign in to continue.',
            style: TextStyle(
              fontSize: 16,
              color: AppColors.dark,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF2F4F7),
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .collection('profile')
              .doc('data')
              .snapshots(),
          builder: (context, profileSnapshot) {
            final profile = profileSnapshot.data?.data() ??
                <String, dynamic>{};

            final name = (profile['name'] ??
                user.displayName ??
                user.email?.split('@').first ??
                'User')
                .toString();

            return Column(
              children: [
                _buildAppleHeader(context, name),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
                    physics: const BouncingScrollPhysics(),
                    children: [
                      _buildAppleProfileCard(context, name),
                      const SizedBox(height: 20),

                      _buildSectionTitle('HEALTH SUMMARY'),
                      const SizedBox(height: 10),
                      _buildAppleStatsGrid(),
                      const SizedBox(height: 24),

                      _buildAppleUploadHero(context),
                      const SizedBox(height: 14),

                      _buildAppleVaultTile(context),
                      const SizedBox(height: 24),

                      _buildSectionTitle('FAVORITE HEALTH TOOLS'),
                      const SizedBox(height: 10),
                      _buildAppleQuickActions(context),
                      const SizedBox(height: 24),
                      _buildSectionTitle('MORE HEALTH SERVICES'),
                      const SizedBox(height: 10),
                      Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          leading: CircleAvatar(
                            backgroundColor: AppColors.pale,
                            child: Icon(
                              Icons.health_and_safety_rounded,
                              color: AppColors.teal,
                            ),
                          ),
                          title: const Text(
                            'Nursing, Ambulance & Health Tools',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.dark,
                            ),
                          ),
                          subtitle: const Text(
                            'Reminders, health tracking and care requests',
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => _open(
                            context,
                            const HealthServicesScreen(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      _buildSectionHeaderWithLink(
                        'UPCOMING CONSULTATION',
                        'View All',
                            () => _open(
                          context,
                          const AppointmentsScreen(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildAppleAppointmentCard(context),
                      const SizedBox(height: 24),

                      _buildSectionHeaderWithLink(
                        'RECENT RECORDS',
                        'See All',
                            () => _open(
                          context,
                          const ReportsScreen(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildAppleRecentReports(context),
                      const SizedBox(height: 24),

                      _buildSectionTitle('MEDICAL ID & EMERGENCY'),
                      const SizedBox(height: 10),
                      _buildAppleEmergencyCard(
                        name: name,
                        bloodGroup:
                        (profile['bloodGroup'] ?? 'Not added').toString(),
                        emergencyContact:
                        (profile['emergencyContact'] ?? '').toString(),
                        city: (profile['city'] ?? '').toString(),
                        allergies:
                        (profile['allergies'] ?? '').toString(),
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

  // APPLE HEALTH HEADER

  Widget _buildAppleHeader(BuildContext context, String name) {
    final now = DateTime.now();

    const months = [
      'JANUARY', 'FEBRUARY', 'MARCH', 'APRIL',
      'MAY', 'JUNE', 'JULY', 'AUGUST',
      'SEPTEMBER', 'OCTOBER', 'NOVEMBER', 'DECEMBER',
    ];

    final dateStr = '${months[now.month - 1]} ${now.day}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      color: const Color(0xFFF2F4F7),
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
                const Text(
                  'Summary',
                  style: TextStyle(
                    color: AppColors.dark,
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.8,
                  ),
                ),
              ],
            ),
          ),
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
          color: Colors.white,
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
                    style: const TextStyle(
                      color: AppColors.dark,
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

  // HEALTH SUMMARY

  Widget _buildAppleStatsGrid() {
    return StreamBuilder(
      stream: _reportService.getReports(),
      builder: (context, reportSnapshot) {
        if (reportSnapshot.hasError) {
          return _appleEmptyTile(
            Icons.cloud_off_rounded,
            'Health statistics could not be loaded.',
          );
        }

        if (reportSnapshot.connectionState == ConnectionState.waiting) {
          return _appleLoadingTile();
        }

        final reports = reportSnapshot.data?.docs ?? [];

        final total = reports.length;
        final parsed =
            reports.where((doc) => _isParsed(doc.data())).length;
        final normal =
            reports.where((doc) => _isNormal(doc.data())).length;
        final attention =
            reports.where((doc) => _needsAttention(doc.data())).length;

        return GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.4,
          children: [
            _appleMetricTile(
              title: 'Total Records',
              value: '$total',
              unit: 'documents',
              icon: Icons.folder_copy_rounded,
              iconColor: AppColors.teal,
            ),
            _appleMetricTile(
              title: 'OCR Processed',
              value: '$parsed',
              unit: 'analyzed',
              icon: Icons.document_scanner_rounded,
              iconColor: AppColors.darkTeal,
            ),
            _appleMetricTile(
              title: 'Normal Results',
              value: '$normal',
              unit: 'verified',
              icon: Icons.check_circle_rounded,
              iconColor: const Color(0xFF10B981),
            ),
            _appleMetricTile(
              title: 'Attention Needed',
              value: '$attention',
              unit: 'flagged',
              icon: Icons.error_rounded,
              iconColor: const Color(0xFFF59E0B),
            ),
          ],
        );
      },
    );
  }

  Widget _appleMetricTile({
    required String title,
    required String value,
    required String unit,
    required IconData icon,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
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
                style: const TextStyle(
                  color: AppColors.dark,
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

  // UPLOAD REPORT

  Widget _buildAppleUploadHero(BuildContext context) {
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
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Upload Medical Report',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Scan document or select PDF/Image',
                      style: TextStyle(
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

  // VAULT LIBRARY

  Widget _buildAppleVaultTile(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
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
        title: const Text(
          'My Vault Library',
          style: TextStyle(
            color: AppColors.dark,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        subtitle: const Text(
          'Browse all saved medical documents',
          style: TextStyle(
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

  // QUICK ACTIONS

  Widget _buildAppleQuickActions(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.35,
      children: [
        _appleActionCard(
          icon: Icons.medical_services_rounded,
          title: 'Upload Report',
          subtitle: 'Save a medical document',
          onTap: () => _open(context, const UploadScreen()),
        ),
        _appleActionCard(
          icon: Icons.auto_awesome_rounded,
          title: 'Ask MedVault AI',
          subtitle: 'Understand health information',
          onTap: () => _open(context, const AIAssistantScreen()),
        ),
        _appleActionCard(
          icon: Icons.folder_copy_rounded,
          title: 'My Reports',
          subtitle: 'Search & filter records',
          onTap: () => _open(context, const ReportsScreen()),
        ),
        _appleActionCard(
          icon: Icons.calendar_month_rounded,
          title: 'Appointments',
          subtitle: 'Doctor consultations',
          onTap: () => _open(context, const AppointmentsScreen()),
        ),
      ],
    );
  }

  Widget _appleActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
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
                  child: Icon(
                    icon,
                    color: AppColors.teal,
                    size: 22,
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.dark,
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

  // SECTION HEADINGS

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

  // APPOINTMENTS

  Widget _buildAppleAppointmentCard(BuildContext context) {
    return StreamBuilder(
      stream: _appointmentService.getAppointments(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _appleEmptyTile(
            Icons.cloud_off_rounded,
            'Appointments could not be loaded.',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return _appleLoadingTile();
        }

        final docs = snapshot.data?.docs ?? [];

        final upcoming = docs.where((doc) {
          final data = doc.data();
          final status =
          (data['status'] ?? 'Upcoming').toString().toLowerCase();
          final date = _date(data['dateTime']);

          return status == 'upcoming' &&
              date != null &&
              date.isAfter(DateTime.now());
        }).toList()
          ..sort((a, b) {
            final dateA = _date(a.data()['dateTime'])!;
            final dateB = _date(b.data()['dateTime'])!;
            return dateA.compareTo(dateB);
          });

        if (upcoming.isEmpty) {
          return _appleEmptyTile(
            Icons.calendar_month_rounded,
            'No upcoming doctor visits.',
            action: 'Book Visit',
            onTap: () => _open(
              context,
              const AddAppointmentScreen(),
            ),
          );
        }

        final data = upcoming.first.data();
        final date = _date(data['dateTime']);

        final time = date == null
            ? ''
            : '${date.hour.toString().padLeft(2, '0')}:'
            '${date.minute.toString().padLeft(2, '0')}';

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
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
              onTap: () => _open(
                context,
                const AppointmentsScreen(),
              ),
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
                            style: const TextStyle(
                              color: AppColors.dark,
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
                              '${_formatDate(date)} â€¢ $time',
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

  // RECENT REPORTS

  Widget _buildAppleRecentReports(BuildContext context) {
    return StreamBuilder(
      stream: _reportService.getReports(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _appleEmptyTile(
            Icons.cloud_off_rounded,
            'Reports could not be loaded.',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return _appleLoadingTile();
        }

        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return _appleEmptyTile(
            Icons.description_outlined,
            'No reports saved yet. Upload your first medical report.',
            action: 'Upload',
            onTap: () => _open(
              context,
              const UploadScreen(),
            ),
          );
        }

        final recent = docs.take(3).toList();

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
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
              final index = entry.key;
              final data = entry.value.data();

              final fileName =
              (data['fileName'] ?? 'Medical report').toString();
              final category =
              (data['category'] ?? 'General').toString();
              final fileType =
              (data['fileType'] ?? '').toString().toLowerCase();
              final date = _date(data['createdAt']);

              final isPdf = fileType.contains('pdf') ||
                  fileName.toLowerCase().endsWith('.pdf');

              return Column(
                children: [
                  ListTile(
                    onTap: () => _open(
                      context,
                      const ReportsScreen(),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    leading: Container(
                      height: 44,
                      width: 44,
                      decoration: BoxDecoration(
                        color: isPdf
                            ? const Color(0xFFFDEDEC)
                            : AppColors.pale,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        isPdf
                            ? Icons.picture_as_pdf_rounded
                            : Icons.image_rounded,
                        color: isPdf
                            ? const Color(0xFFD9534F)
                            : AppColors.teal,
                        size: 24,
                      ),
                    ),
                    title: Text(
                      fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.dark,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    subtitle: Text(
                      '$category â€¢ ${_formatDate(date)}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.muted,
                      size: 22,
                    ),
                  ),
                  if (index < recent.length - 1)
                    const Divider(
                      height: 1,
                      indent: 70,
                      color: AppColors.border,
                    ),
                ],
              );
            }).toList(),
          ),
        );
      },
    );
  }

  // MEDICAL ID AND EMERGENCY

  Widget _buildAppleEmergencyCard({
    required String name,
    required String bloodGroup,
    required String emergencyContact,
    required String city,
    required String allergies,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.emergencyBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.emergencyBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.health_and_safety_rounded,
                color: AppColors.red,
                size: 22,
              ),
              SizedBox(width: 8),
              Text(
                'MEDICAL ID',
                style: TextStyle(
                  color: AppColors.red,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            name,
            style: const TextStyle(
              color: AppColors.dark,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _emergencyCell('Blood Group', bloodGroup),
              ),
              Expanded(
                child: _emergencyCell(
                  'Known Allergies',
                  allergies.isEmpty ? 'None recorded' : allergies,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _emergencyCell(
                  'Emergency Contact',
                  emergencyContact.isEmpty
                      ? 'None recorded'
                      : emergencyContact,
                ),
              ),
              Expanded(
                child: _emergencyCell(
                  'City Location',
                  city.isEmpty ? 'None recorded' : city,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _emergencyCell(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.dark,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  // EMPTY AND LOADING STATES

  Widget _appleEmptyTile(
      IconData icon,
      String message, {
        String? action,
        VoidCallback? onTap,
      }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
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

  Widget _appleLoadingTile() {
    return Container(
      height: 72,
      decoration: BoxDecoration(
        color: Colors.white,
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

