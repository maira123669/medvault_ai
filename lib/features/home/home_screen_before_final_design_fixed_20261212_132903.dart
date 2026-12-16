import '../care_assist/care_assist_screen.dart';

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
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEAF0EE)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x100B6E69),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            _open(context, const CareAssistScreen());
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  height: 50,
                  width: 50,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE6F5F0),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.health_and_safety_rounded,
                    color: Color(0xFF0B6E69),
                    size: 27,
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              'AI Care Assist',
                              style: TextStyle(
                                color: Color(0xFF1A2B2A),
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          SizedBox(width: 7),
                          Text(
                            'AI',
                            style: TextStyle(
                              color: Color(0xFF0B8A76),
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Photo checks and symptom notes',
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: Color(0xFF0B6E69),
                  size: 17,
                ),
              ],
            ),
          ),
        ),
      ),
    );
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
      backgroundColor: const Color(0xFFF4F7F6),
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

            final bloodGroup =
                (profile['bloodGroup'] ?? root['bloodGroup'] ?? 'Not added')
                    .toString();
            final emergencyContact =
                (profile['emergencyContact'] ?? root['emergencyContact'] ?? '')
                    .toString();
            final city = (profile['city'] ?? root['city'] ?? '').toString();
            final allergies = (profile['allergies'] ?? root['allergies'] ?? '')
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
                      const SizedBox(height: 14),
                      _buildCareAssistHero(context),
                      const SizedBox(height: 24),

                      _buildAppleUploadHero(context),
                      const SizedBox(height: 14),

                      _buildAppleVaultTile(context),
                      const SizedBox(height: 24),

                      _buildSectionTitle('HEALTH SERVICES & CARE'),
                      const SizedBox(height: 10),
                      _buildAppleServicesHero(context),
                      const SizedBox(height: 24),

                      _buildSectionTitle('FAVORITE HEALTH TOOLS'),
                      const SizedBox(height: 10),
                      _buildAppleQuickActions(context),
                      const SizedBox(height: 24),

                      _buildSectionHeaderWithLink(
                        'UPCOMING CONSULTATION',
                        'View All',
                        () => _open(context, const AppointmentsScreen()),
                      ),
                      const SizedBox(height: 10),
                      _buildAppleAppointmentCard(context),
                      const SizedBox(height: 24),

                      _sectionHeaderWithLink(
                        'RECENT RECORDS',
                        'See All',
                        () => _open(context, const ReportsScreen()),
                      ),
                      const SizedBox(height: 10),
                      _buildAppleRecentReports(context),
                      const SizedBox(height: 24),

                      _buildSectionTitle('MEDICAL ID & EMERGENCY'),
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
  Widget _buildAppleHeader(BuildContext context, String name) {
    final now = DateTime.now();
    final greeting = now.hour < 12
        ? 'GOOD MORNING'
        : now.hour < 17
        ? 'GOOD AFTERNOON'
        : 'GOOD EVENING';

    const months = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC',
    ];

    final dateStr = '${months[now.month - 1]} ${now.day}, ${now.year}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 27),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0B6E69), Color(0xFF10988B), Color(0xFF16A085)],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 42,
                width: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.17),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.25),
                  ),
                ),
                child: const Icon(
                  Icons.health_and_safety_rounded,
                  color: Colors.white,
                  size: 25,
                ),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MEDVAULT AI',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.3,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'YOUR PERSONAL HEALTH COMPANION',
                      style: TextStyle(
                        color: Color(0xFFD8F5EF),
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
              Material(
                color: Colors.white.withValues(alpha: 0.17),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => _open(context, const ProfileScreen()),
                  child: SizedBox(
                    height: 46,
                    width: 46,
                    child: Center(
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
                ),
              ),
            ],
          ),
          const SizedBox(height: 27),
          Text(
            greeting,
            style: const TextStyle(
              color: Color(0xFFD5F4ED),
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Your health,\\nyour priority.',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 29,
              height: 1.12,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.7,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.calendar_today_rounded,
                color: Color(0xFFD5F4ED),
                size: 13,
              ),
              const SizedBox(width: 7),
              Text(
                dateStr,
                style: const TextStyle(
                  color: Color(0xFFE5FAF5),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              const Icon(
                Icons.verified_user_rounded,
                color: Color(0xFFD5F4ED),
                size: 15,
              ),
              const SizedBox(width: 5),
              const Text(
                'HEALTH VAULT',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAppleProfileCard(BuildContext context, String name) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(23),
      child: InkWell(
        onTap: () => _open(context, const ProfileScreen()),
        borderRadius: BorderRadius.circular(23),
        child: Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(23),
            border: Border.all(color: const Color(0xFFE5F0EC)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF164D43).withValues(alpha: 0.055),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                height: 54,
                width: 54,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFDDF7EF), Color(0xFFBDEBDD)],
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                alignment: Alignment.center,
                child: Text(
                  _initials(name),
                  style: const TextStyle(
                    color: AppColors.darkTeal,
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
                      'YOUR HEALTH PROFILE',
                      style: TextStyle(
                        color: AppColors.teal,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.dark,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Personal Health Vault & ID',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                height: 34,
                width: 34,
                decoration: BoxDecoration(
                  color: AppColors.pale,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: AppColors.teal,
                  size: 15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // APPLE HEALTH METRIC STATS
  Widget _buildAppleStatsGrid() {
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
              iconColor: const Color(0xFF0B6E69),
            ),
            _appleMetricTile(
              title: 'OCR Processed',
              value: '$parsed',
              unit: 'analyzed',
              icon: Icons.document_scanner_rounded,
              iconColor: const Color(0xFF16A085),
            ),
            _appleMetricTile(
              title: 'Normal Results',
              value: '$normal',
              unit: 'verified',
              icon: Icons.check_circle_rounded,
              iconColor: const Color(0xFF159B75),
            ),
            _appleMetricTile(
              title: 'Attention Needed',
              value: '$attention',
              unit: 'flagged',
              icon: Icons.error_rounded,
              iconColor: const Color(0xFFE49A32),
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
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEAF0EE)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x100B6E69),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Container(
                height: 34,
                width: 34,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: iconColor, size: 19),
              ),
              const Spacer(),
              const Icon(
                Icons.arrow_outward_rounded,
                color: Color(0xFFB0BFBA),
                size: 16,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: const TextStyle(
                  color: Color(0xFF1A2B2A),
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                ),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  unit,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppleUploadHero(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0B6E69), Color(0xFF16A085)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x260B6E69),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () => _open(context, const UploadScreen()),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(19),
            child: Row(
              children: [
                Container(
                  height: 50,
                  width: 50,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.cloud_upload_rounded,
                    color: Colors.white,
                    size: 27,
                  ),
                ),
                const SizedBox(width: 15),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Upload Medical Report',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Scan document or select PDF/Image',
                        style: TextStyle(
                          color: Color(0xFFE0F4EF),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAppleVaultTile(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEAF0EE)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x100B6E69),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        onTap: () => _open(context, const ReportsScreen()),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        leading: Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: const Color(0xFFEAF6F2),
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(
            Icons.folder_rounded,
            color: Color(0xFF0B6E69),
            size: 24,
          ),
        ),
        title: const Text(
          'My Vault Library',
          style: TextStyle(
            color: Color(0xFF1A2B2A),
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        subtitle: const Text(
          'Browse all saved medical documents',
          style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios_rounded,
          color: Color(0xFF94A3A0),
          size: 17,
        ),
      ),
    );
  }

  Widget _buildAppleServicesHero(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEAF0EE)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x100B6E69),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        onTap: () => _open(context, const HealthServicesScreen()),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        leading: Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: const Color(0xFFEAF6F2),
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(
            Icons.health_and_safety_rounded,
            color: Color(0xFF0B6E69),
            size: 25,
          ),
        ),
        title: const Text(
          'Healthcare Services & Reminders',
          style: TextStyle(
            color: Color(0xFF1A2B2A),
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
        subtitle: const Text(
          'Hospitals Ã¢â‚¬Â¢ Home Nursing Ã¢â‚¬Â¢ Reminders',
          style: TextStyle(
            color: Color(0xFF64748B),
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios_rounded,
          color: Color(0xFF94A3A0),
          size: 17,
        ),
      ),
    );
  }

  Widget _buildAppleQuickActions(BuildContext context) {
    final actions = <Widget Function()>[
      () => SizedBox(
        width: 164,
        child: _appleActionCard(
          icon: Icons.local_hospital_rounded,
          title: 'Nearby Hospitals',
          subtitle: 'OpenStreetMap finder',
          onTap: () => _open(context, const HealthServicesScreen()),
        ),
      ),
      () => SizedBox(
        width: 164,
        child: _appleActionCard(
          icon: Icons.auto_awesome_rounded,
          title: 'Ask Gemini AI',
          subtitle: 'Analyze lab results',
          onTap: () => _open(context, const AIAssistantScreen()),
        ),
      ),
      () => SizedBox(
        width: 164,
        child: _appleActionCard(
          icon: Icons.medication_rounded,
          title: 'Medicine Reminders',
          subtitle: 'Daily notifications',
          onTap: () => _open(context, const HealthServicesScreen()),
        ),
      ),
      () => SizedBox(
        width: 164,
        child: _appleActionCard(
          icon: Icons.calendar_month_rounded,
          title: 'Appointments',
          subtitle: 'Doctor consultations',
          onTap: () => _open(context, const AppointmentsScreen()),
        ),
      ),
    ];

    return SizedBox(
      height: 132,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: actions.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) => actions[index](),
      ),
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
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F0B6E69),
            blurRadius: 14,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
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
                      style: const TextStyle(
                        color: Color(0xFF1A2B2A),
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
                        color: Color(0xFF64748B),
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
            Icons.cloud_off_rounded,
            'Appointments could not be loaded.',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return _appleLoadingTile();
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
          return _appleEmptyTile(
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
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0F0B6E69),
                blurRadius: 14,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: () => _open(context, const AppointmentsScreen()),
              borderRadius: BorderRadius.circular(16),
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
                              color: Color(0xFF1A2B2A),
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            (data['specialty'] ?? 'Consultation').toString(),
                            style: const TextStyle(
                              color: Color(0xFF64748B),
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
                              '${_formatDate(date)} ÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡Ãƒâ€šÃ‚Â¬ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â¢ ${date == null ? '' : '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}'}',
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
                      color: Color(0xFF64748B),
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
            onTap: () => _open(context, const UploadScreen()),
          );
        }

        final recent = docs.take(3).toList();

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0F0B6E69),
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

              final fileName = (data['fileName'] ?? 'Medical report')
                  .toString();
              final category = (data['category'] ?? 'General').toString();
              final fileType = (data['fileType'] ?? '')
                  .toString()
                  .toLowerCase();
              final date = _date(data['createdAt']);

              final isPdf =
                  fileType.contains('pdf') ||
                  fileName.toLowerCase().endsWith('.pdf');

              return Column(
                children: [
                  ListTile(
                    onTap: () => _open(context, const ReportsScreen()),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    leading: Container(
                      height: 44,
                      width: 44,
                      decoration: BoxDecoration(
                        color: isPdf ? const Color(0xFFFDEDEC) : AppColors.pale,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        isPdf
                            ? Icons.picture_as_pdf_rounded
                            : Icons.image_rounded,
                        color: isPdf ? const Color(0xFFD9534F) : AppColors.teal,
                        size: 24,
                      ),
                    ),
                    title: Text(
                      fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF1A2B2A),
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    subtitle: Text(
                      '$category ÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡Ãƒâ€šÃ‚Â¬ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â¢ ${_formatDate(date)}',
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 12,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFF64748B),
                      size: 22,
                    ),
                  ),
                  if (idx < recent.length - 1)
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
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFEE2E2), width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F0B6E69),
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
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
              color: Color(0xFF1A2B2A),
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
        color: const Color(0xFFF4F7F6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: Color(0xFF64748B)),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF64748B),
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
              color: Color(0xFF1A2B2A),
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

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
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F0B6E69),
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
                color: Color(0xFF64748B),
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
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Center(
        child: CircularProgressIndicator(color: AppColors.teal, strokeWidth: 2),
      ),
    );
  }
}

