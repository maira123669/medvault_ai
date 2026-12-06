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

  String _firstName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'User';
    return trimmed.split(RegExp(r'\s+')).first;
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

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text(
            'Please sign in to continue.',
            style: TextStyle(fontSize: 16, color: AppColors.dark),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .snapshots(),
          builder: (context, profileSnapshot) {
            final profile = profileSnapshot.data?.data() ?? {};

            final name =
                (profile['name'] ??
                        user.displayName ??
                        user.email?.split('@').first ??
                        'User')
                    .toString();

            return Column(
              children: [
                _buildHeader(context, name),
                Expanded(
                  child: CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 30),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                            _buildProfileStrip(context, name),
                            const SizedBox(height: 18),

                            _buildStatistics(),
                            const SizedBox(height: 20),

                            _buildUploadButton(context),
                            const SizedBox(height: 12),

                            _buildVaultButton(context),
                            const SizedBox(height: 24),

                            _buildSectionHeading(
                              'Quick Health Access',
                              'Your health tools and AI assistance',
                            ),
                            const SizedBox(height: 12),

                            _buildQuickActions(context),
                            const SizedBox(height: 24),

                            _buildSectionHeading(
                              'Upcoming Appointment',
                              'Your next scheduled doctor visit',
                              trailing: _viewAllButton(
                                context,
                                const AppointmentsScreen(),
                              ),
                            ),
                            const SizedBox(height: 12),

                            _buildUpcomingAppointment(context),
                            const SizedBox(height: 24),

                            _buildSectionHeading(
                              'Recent Medical Reports',
                              'Your latest saved health records',
                              trailing: _viewAllButton(
                                context,
                                const ReportsScreen(),
                              ),
                            ),
                            const SizedBox(height: 12),

                            _buildRecentReports(context),
                            const SizedBox(height: 24),

                            _buildEmergencyCard(
                              name: name,
                              bloodGroup: (profile['bloodGroup'] ?? 'Not added')
                                  .toString(),
                              emergencyContact:
                                  (profile['emergencyContact'] ?? '')
                                      .toString(),
                              city: (profile['city'] ?? '').toString(),
                              allergies: (profile['allergies'] ?? '')
                                  .toString(),
                            ),
                          ]),
                        ),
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

  // HEADER

  Widget _buildHeader(BuildContext context, String name) {
    final now = DateTime.now();

    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];

    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    final dateLabel =
        '${weekdays[now.weekday - 1]}, ${now.day} ${months[now.month - 1]}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 18, 16),
      decoration: const BoxDecoration(
        color: AppColors.pale,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Assalamu Alaikum,',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _firstName(name),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.dark,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  dateLabel,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          _headerButton(Icons.notifications_none_rounded, () {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                const SnackBar(
                  content: Text('You are all caught up.'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
          }),
          const SizedBox(width: 8),
          _headerButton(
            Icons.settings_outlined,
            () => _open(context, const ProfileScreen()),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: () => _open(context, const ProfileScreen()),
            borderRadius: BorderRadius.circular(30),
            child: Container(
              height: 44,
              width: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [AppColors.darkTeal, AppColors.teal],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(
                  color: Colors.white,
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.teal.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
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

  Widget _headerButton(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          height: 42,
          width: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
          ),
          child: Icon(icon, color: AppColors.dark, size: 21),
        ),
      ),
    );
  }

  // PROFILE SHORTCUTS

  Widget _buildProfileStrip(BuildContext context, String name) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.dark.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 52,
            width: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.pale,
              border: Border.all(color: AppColors.teal.withValues(alpha: 0.3)),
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
                const Text(
                  'Personal Health Vault',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.dark,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: () => _open(context, const ProfileScreen()),
            icon: const Icon(Icons.edit_outlined, size: 16),
            label: const Text('Edit'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.teal,
              side: BorderSide(color: AppColors.teal.withValues(alpha: 0.4)),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // STATISTICS

  Widget _buildStatistics() {
    return StreamBuilder(
      stream: _reportService.getReports(),
      builder: (context, reportSnapshot) {
        final reports = reportSnapshot.data?.docs ?? [];

        final total = reports.length;
        final parsed = reports.where((doc) => _isParsed(doc.data())).length;
        final normal = reports.where((doc) => _isNormal(doc.data())).length;
        final attention = reports
            .where((doc) => _needsAttention(doc.data()))
            .length;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: AppColors.dark.withValues(alpha: 0.03),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _statCell(
                      '$total',
                      'TOTAL REPORTS',
                      AppColors.teal,
                      Icons.folder_copy_outlined,
                    ),
                  ),
                  _statDivider(),
                  Expanded(
                    child: _statCell(
                      '$parsed',
                      'PARSED OCR',
                      AppColors.darkTeal,
                      Icons.document_scanner_outlined,
                    ),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 13),
                child: Divider(height: 1, color: AppColors.border),
              ),
              Row(
                children: [
                  Expanded(
                    child: _statCell(
                      '$normal',
                      'NORMAL LABS',
                      const Color(0xFF10B981),
                      Icons.check_circle_outline_rounded,
                    ),
                  ),
                  _statDivider(),
                  Expanded(
                    child: _statCell(
                      '$attention',
                      'NEED ATTENTION',
                      const Color(0xFFF59E0B),
                      Icons.info_outline_rounded,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _statDivider() {
    return Container(width: 1, height: 56, color: AppColors.border);
  }

  Widget _statCell(String value, String label, Color color, IconData icon) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 25,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }

  // MAIN ACTION BUTTONS

  Widget _buildUploadButton(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.teal.withValues(alpha: 0.22),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: AppColors.teal,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: () => _open(context, const UploadScreen()),
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Row(
              children: [
                Container(
                  height: 48,
                  width: 48,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.cloud_upload_outlined,
                    color: Colors.white,
                    size: 27,
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Upload Medical Report',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Scan document or select PDF/Image',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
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
      ),
    );
  }

  Widget _buildVaultButton(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => _open(context, const ReportsScreen()),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: AppColors.dark.withValues(alpha: 0.02),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.pale,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.folder_open_outlined,
                  color: AppColors.teal,
                  size: 22,
                ),
              ),
              const SizedBox(width: 13),
              const Expanded(
                child: Text(
                  'My Vault Library',
                  style: TextStyle(
                    color: AppColors.dark,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Text(
                'View all records',
                style: TextStyle(
                  color: AppColors.teal,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 6),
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

  // QUICK ACTIONS

  Widget _buildQuickActions(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.35,
      children: [
        _actionCard(
          icon: Icons.medical_information_outlined,
          title: 'Upload Report',
          subtitle: 'Save a medical record',
          onTap: () => _open(context, const UploadScreen()),
        ),
        _actionCard(
          icon: Icons.auto_awesome_outlined,
          title: 'Ask MedVault AI',
          subtitle: 'Analyze health data',
          onTap: () => _open(context, const AIAssistantScreen()),
        ),
        _actionCard(
          icon: Icons.folder_open_outlined,
          title: 'My Reports',
          subtitle: 'Browse saved records',
          onTap: () => _open(context, const ReportsScreen()),
        ),
        _actionCard(
          icon: Icons.calendar_month_outlined,
          title: 'Appointments',
          subtitle: 'Manage doctor visits',
          onTap: () => _open(context, const AppointmentsScreen()),
        ),
      ],
    );
  }

  Widget _actionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: AppColors.dark.withValues(alpha: 0.025),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 40,
                width: 40,
                decoration: BoxDecoration(
                  color: AppColors.pale,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.teal, size: 22),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.dark,
                  fontSize: 13,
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
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // SECTION HEADINGS

  Widget _buildSectionHeading(
    String title,
    String subtitle, {
    Widget? trailing,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.dark,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) trailing,
      ],
    );
  }

  Widget _viewAllButton(BuildContext context, Widget screen) {
    return TextButton(
      onPressed: () => _open(context, screen),
      style: TextButton.styleFrom(
        foregroundColor: AppColors.teal,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: const Text(
        'View All ›',
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
      ),
    );
  }

  // UPCOMING APPOINTMENT

  Widget _buildUpcomingAppointment(BuildContext context) {
    return StreamBuilder(
      stream: _appointmentService.getAppointments(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _emptyCard(
            Icons.cloud_off_outlined,
            'Appointments could not be loaded.',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingCard();
        }

        final docs = snapshot.data?.docs ?? [];

        final upcoming =
            docs.where((doc) {
              final data = doc.data();
              final status = (data['status'] ?? 'Upcoming')
                  .toString()
                  .toLowerCase();
              final date = _date(data['dateTime']);

              return status == 'upcoming' &&
                  date != null &&
                  date.isAfter(DateTime.now());
            }).toList()..sort((a, b) {
              return _date(a.data()['dateTime'])!
                  .compareTo(_date(b.data()['dateTime'])!);
            });

        if (upcoming.isEmpty) {
          return _emptyCard(
            Icons.calendar_today_outlined,
            'No upcoming appointments. Schedule your next visit here.',
            action: 'Book Visit',
            onTap: () => _open(context, const AddAppointmentScreen()),
          );
        }

        final data = upcoming.first.data();
        final date = _date(data['dateTime']);

        return Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: () => _open(context, const AppointmentsScreen()),
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.dark.withValues(alpha: 0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    height: 52,
                    width: 52,
                    decoration: BoxDecoration(
                      color: AppColors.pale,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.medical_services_outlined,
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
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          (data['specialty'] ?? 'Consultation').toString(),
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.pale,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${_formatDate(date)} • ${date == null ? '' : '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}'}',
                            style: const TextStyle(
                              color: AppColors.teal,
                              fontSize: 11,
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
        );
      },
    );
  }

  // RECENT REPORTS

  Widget _buildRecentReports(BuildContext context) {
    return StreamBuilder(
      stream: _reportService.getReports(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _emptyCard(
            Icons.cloud_off_outlined,
            'Reports could not be loaded.',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingCard();
        }

        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return _emptyCard(
            Icons.description_outlined,
            'No reports saved yet. Upload your first medical report.',
            action: 'Upload',
            onTap: () => _open(context, const UploadScreen()),
          );
        }

        final recent = docs.take(3).toList();

        return Column(
          children: recent.map((doc) {
            final data = doc.data();

            final fileName = (data['fileName'] ?? 'Medical report').toString();

            final category = (data['category'] ?? 'General').toString();

            final fileType = (data['fileType'] ?? '').toString().toLowerCase();

            final date = _date(data['createdAt']);

            final isPdf =
                fileType.contains('pdf') ||
                fileName.toLowerCase().endsWith('.pdf');

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.dark.withValues(alpha: 0.02),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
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
                          ? Icons.picture_as_pdf_outlined
                          : Icons.image_outlined,
                      color: isPdf
                          ? const Color(0xFFD9534F)
                          : AppColors.teal,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fileName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.dark,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$category • ${_formatDate(date)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 11,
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
            );
          }).toList(),
        );
      },
    );
  }

  // EMERGENCY CARD

  Widget _buildEmergencyCard({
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
        boxShadow: [
          BoxShadow(
            color: AppColors.red.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.health_and_safety_outlined,
                color: AppColors.red,
                size: 22,
              ),
              SizedBox(width: 8),
              Text(
                'Medical Emergency Health Card',
                style: TextStyle(
                  color: AppColors.dark,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            name,
            style: const TextStyle(
              color: AppColors.dark,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _emergencyInfo('Blood Group', bloodGroup)),
              Expanded(
                child: _emergencyInfo(
                  'Known Allergies',
                  allergies.isEmpty ? 'None recorded' : allergies,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _emergencyInfo(
                  'Emergency Contact',
                  emergencyContact.isEmpty ? 'None recorded' : emergencyContact,
                ),
              ),
              Expanded(
                child: _emergencyInfo(
                  'City Location',
                  city.isEmpty ? 'None recorded' : city,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Keep your emergency parameters updated in your profile settings.',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emergencyInfo(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppColors.muted, fontSize: 11),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 2,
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

  // EMPTY STATE

  Widget _emptyCard(
    IconData icon,
    String message, {
    String? action,
    VoidCallback? onTap,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.teal, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
          if (action != null && onTap != null)
            TextButton(
              onPressed: onTap,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.teal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                action,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 70,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: const Center(
        child: SizedBox(
          height: 22,
          width: 22,
          child: CircularProgressIndicator(
            color: AppColors.teal,
            strokeWidth: 2,
          ),
        ),
      ),
    );
  }
}
