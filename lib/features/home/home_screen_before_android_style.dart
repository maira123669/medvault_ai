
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

  String _firstName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'User';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  // These helpers only count reports when the relevant information
  // is explicitly present in the saved Firestore document.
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
        body: Center(child: Text('Please sign in to continue.')),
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

            final name = (profile['name'] ??
                user.displayName ??
                user.email?.split('@').first ??
                'User')
                .toString();

            return Column(
              children: [
                // Fixed header: remains visible when the page scrolls.
                _buildHeader(context, name),

                Expanded(
                  child: CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(18, 15, 18, 25),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                            _buildProfileStrip(context, name),

                            const SizedBox(height: 17),

                            _buildStatistics(),

                            const SizedBox(height: 19),

                            _buildUploadButton(context),

                            const SizedBox(height: 12),

                            _buildVaultButton(context),

                            const SizedBox(height: 21),

                            _buildSectionHeading(
                              'Quick Access',
                              'Your health tools',
                            ),

                            const SizedBox(height: 11),

                            _buildQuickActions(context),

                            const SizedBox(height: 22),

                            _buildSectionHeading(
                              'Upcoming Appointment',
                              'Your next scheduled visit',
                              trailing: _viewAllButton(
                                context,
                                const AppointmentsScreen(),
                              ),
                            ),

                            const SizedBox(height: 10),

                            _buildUpcomingAppointment(context),

                            const SizedBox(height: 22),

                            _buildSectionHeading(
                              'Recent Reports',
                              'Your latest saved records',
                              trailing: _viewAllButton(
                                context,
                                const ReportsScreen(),
                              ),
                            ),

                            const SizedBox(height: 10),

                            _buildRecentReports(context),

                            const SizedBox(height: 22),

                            _buildEmergencyCard(
                              name: name,
                              bloodGroup:
                              (profile['bloodGroup'] ?? 'Not added')
                                  .toString(),
                              emergencyContact:
                              (profile['emergencyContact'] ?? '')
                                  .toString(),
                              city: (profile['city'] ?? '').toString(),
                              allergies:
                              (profile['allergies'] ?? '').toString(),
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
      'Monday', 'Tuesday', 'Wednesday', 'Thursday',
      'Friday', 'Saturday', 'Sunday',
    ];

    const months = [
      'January', 'February', 'March', 'April',
      'May', 'June', 'July', 'August',
      'September', 'October', 'November', 'December',
    ];

    final dateLabel =
        '${weekdays[now.weekday - 1]}, ${now.day} ${months[now.month - 1]}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 12, 15, 13),
      decoration: BoxDecoration(
        color: AppColors.pale,
        border: Border(
          bottom: BorderSide(color: AppColors.border),
        ),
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
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _firstName(name),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.dark,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  dateLabel,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          _headerButton(
            Icons.notifications_none_rounded,
                () {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(
                    content: Text('You are all caught up.'),
                  ),
                );
            },
          ),
          const SizedBox(width: 7),
          _headerButton(
            Icons.settings_outlined,
                () => _open(context, const ProfileScreen()),
          ),
          const SizedBox(width: 7),
          InkWell(
            onTap: () => _open(context, const ProfileScreen()),
            borderRadius: BorderRadius.circular(30),
            child: Container(
              height: 39,
              width: 39,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(
                  color: AppColors.teal.withValues(alpha: 0.25),
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                _initials(name),
                style: const TextStyle(
                  color: AppColors.teal,
                  fontSize: 13,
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
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          height: 38,
          width: 38,
          child: Icon(icon, color: AppColors.dark, size: 19),
        ),
      ),
    );
  }

  // PROFILE SHORTCUTS

  Widget _buildProfileStrip(BuildContext context, String name) {
    return Row(
      children: [
        Container(
          height: 67,
          width: 67,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
          ),
          alignment: Alignment.center,
          child: Text(
            _initials(name),
            style: const TextStyle(
              color: AppColors.teal,
              fontSize: 23,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'My Profile',
              style: TextStyle(
                color: AppColors.dark,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              _firstName(name),
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 11,
              ),
            ),
          ],
        ),
        const Spacer(),
        OutlinedButton.icon(
          onPressed: () => _open(context, const ProfileScreen()),
          icon: const Icon(Icons.edit_outlined, size: 14),
          label: const Text('Edit'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.teal,
            side: BorderSide(
              color: AppColors.teal.withValues(alpha: 0.35),
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            textStyle: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  // STATISTICS

  Widget _buildStatistics() {
    return StreamBuilder(
      stream: _reportService.getReports(),
      builder: (context, reportSnapshot) {
        final reports = reportSnapshot.data?.docs ?? [];

        final total = reports.length;
        final parsed = reports
            .where((doc) => _isParsed(doc.data()))
            .length;
        final normal = reports
            .where((doc) => _isNormal(doc.data()))
            .length;
        final attention = reports
            .where((doc) => _needsAttention(doc.data()))
            .length;

        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 13,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: AppColors.dark.withValues(alpha: 0.025),
                blurRadius: 10,
                offset: const Offset(0, 3),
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
                      'REPORTS',
                      AppColors.teal,
                      Icons.folder_copy_outlined,
                    ),
                  ),
                  _statDivider(),
                  Expanded(
                    child: _statCell(
                      '$parsed',
                      'PARSED',
                      AppColors.darkTeal,
                      Icons.document_scanner_outlined,
                    ),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 11),
                child: Divider(height: 1, color: AppColors.border),
              ),
              Row(
                children: [
                  Expanded(
                    child: _statCell(
                      '$normal',
                      'NORMAL',
                      const Color(0xFF16A77A),
                      Icons.check_circle_outline_rounded,
                    ),
                  ),
                  _statDivider(),
                  Expanded(
                    child: _statCell(
                      '$attention',
                      'NEED ATTENTION',
                      const Color(0xFFB97932),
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
    return Container(
      width: 1,
      height: 54,
      color: AppColors.border,
    );
  }

  Widget _statCell(
      String value,
      String label,
      Color color,
      IconData icon,
      ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 5),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 23,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 9,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  // MAIN ACTION BUTTONS

  Widget _buildUploadButton(BuildContext context) {
    return Material(
      color: AppColors.teal,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () => _open(context, const UploadScreen()),
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 15,
            vertical: 13,
          ),
          child: Row(
            children: [
              Container(
                height: 43,
                width: 43,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.cloud_upload_outlined,
                  color: Colors.white,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Upload a report',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Add a medical record to your vault',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: Colors.white,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVaultButton(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: () => _open(context, const ReportsScreen()),
        borderRadius: BorderRadius.circular(13),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.folder_open_outlined,
                color: AppColors.teal,
                size: 21,
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Text(
                  'My Vault',
                  style: TextStyle(
                    color: AppColors.dark,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Text(
                'View records',
                style: TextStyle(
                  color: AppColors.teal,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 5),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.muted,
                size: 20,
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
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.42,
      children: [
        _actionCard(
          icon: Icons.medical_information_outlined,
          title: 'Upload Report',
          subtitle: 'Save a medical record',
          onTap: () => _open(context, const UploadScreen()),
        ),
        _actionCard(
          icon: Icons.auto_awesome_outlined,
          title: 'Ask AI',
          subtitle: 'Understand health information',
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
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                height: 39,
                width: 39,
                decoration: BoxDecoration(
                  color: AppColors.pale,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  icon,
                  color: AppColors.teal,
                  size: 21,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.dark,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 9,
                        height: 1.3,
                      ),
                    ),
                  ],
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
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 10,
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
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: const Text(
        'View all',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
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

        final upcoming = docs.where((doc) {
          final data = doc.data();
          final status = (data['status'] ?? 'Upcoming')
              .toString()
              .toLowerCase();
          final date = _date(data['dateTime']);

          return status == 'upcoming' &&
              date != null &&
              date.isAfter(DateTime.now());
        }).toList()
          ..sort((a, b) {
            return _date(a.data()['dateTime'])!
                .compareTo(_date(b.data()['dateTime'])!);
          });

        if (upcoming.isEmpty) {
          return _emptyCard(
            Icons.calendar_today_outlined,
            'No upcoming appointments. Schedule your next visit here.',
            action: 'Add',
            onTap: () => _open(context, const AddAppointmentScreen()),
          );
        }

        final data = upcoming.first.data();
        final date = _date(data['dateTime']);

        return Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          child: InkWell(
            onTap: () => _open(context, const AppointmentsScreen()),
            borderRadius: BorderRadius.circular(15),
            child: Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Container(
                    height: 49,
                    width: 49,
                    decoration: BoxDecoration(
                      color: AppColors.pale,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.medical_services_outlined,
                      color: AppColors.teal,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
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
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          (data['specialty'] ?? 'Appointment').toString(),
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 10,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${_formatDate(date)} • ${date == null ? '' : '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}'}',
                          style: const TextStyle(
                            color: AppColors.teal,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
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

            final fileName =
            (data['fileName'] ?? 'Medical report').toString();

            final category =
            (data['category'] ?? 'General').toString();

            final fileType =
            (data['fileType'] ?? '').toString().toLowerCase();

            final date = _date(data['createdAt']);

            final isPdf = fileType.contains('pdf') ||
                fileName.toLowerCase().endsWith('.pdf');

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Container(
                    height: 40,
                    width: 40,
                    decoration: BoxDecoration(
                      color: AppColors.pale,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isPdf
                          ? Icons.picture_as_pdf_outlined
                          : Icons.image_outlined,
                      color: AppColors.teal,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 10),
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
                            fontSize: 11,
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
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.muted,
                    size: 20,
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
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.emergencyBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.emergencyBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.health_and_safety_outlined,
                color: AppColors.red,
                size: 20,
              ),
              SizedBox(width: 8),
              Text(
                'Emergency Card',
                style: TextStyle(
                  color: AppColors.dark,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Text(
            name,
            style: const TextStyle(
              color: AppColors.dark,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _emergencyInfo('Blood Group', bloodGroup),
              ),
              Expanded(
                child: _emergencyInfo(
                  'Allergies',
                  allergies.isEmpty ? 'Not recorded' : allergies,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: _emergencyInfo(
                  'Emergency Contact',
                  emergencyContact.isEmpty
                      ? 'Not recorded'
                      : emergencyContact,
                ),
              ),
              Expanded(
                child: _emergencyInfo(
                  'City',
                  city.isEmpty ? 'Not recorded' : city,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          const Text(
            'Keep your emergency information updated in your profile.',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emergencyInfo(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(right: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 9,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.dark,
              fontSize: 11,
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.teal, size: 23),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 10,
                height: 1.4,
              ),
            ),
          ),
          if (action != null && onTap != null)
            TextButton(
              onPressed: onTap,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.teal,
                padding: const EdgeInsets.symmetric(horizontal: 5),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                action,
                style: const TextStyle(
                  fontSize: 10,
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
      height: 65,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: const Center(
        child: SizedBox(
          height: 20,
          width: 20,
          child: CircularProgressIndicator(
            color: AppColors.teal,
            strokeWidth: 2,
          ),
        ),
      ),
    );
  }
}
