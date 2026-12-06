import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/appointment_service.dart';
import '../../core/services/report_service.dart';
import '../ai_assistant/ai_assistant_screen.dart';
import '../appointments/add_appointment_screen.dart';
import '../appointments/appointments_screen.dart';
import '../reports/reports_screen.dart';
import '../reports/upload_screen.dart';
import '../profile/profile_screen.dart';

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

  String _firstName(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return 'there';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  String _initials(String value) {
    final parts = value.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'M';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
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
          builder: (context, snapshot) {
            final profile = snapshot.data?.data() ?? <String, dynamic>{};
            final name =
                (profile['name'] ??
                        user.displayName ??
                        user.email?.split('@').first ??
                        'Maira')
                    .toString();

            return ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
              children: [
                _buildHeader(context, name),
                const SizedBox(height: 22),
                _buildStats(),
                const SizedBox(height: 18),
                _buildUploadButton(context),
                const SizedBox(height: 12),
                _buildMedicationNote(),
                const SizedBox(height: 24),
                _sectionTitle(
                  'Your health space',
                  'Everything important, in one place',
                ),
                const SizedBox(height: 12),
                _buildShortcuts(context),
                const SizedBox(height: 24),
                _sectionTitle(
                  'Upcoming appointment',
                  'Your next scheduled visit',
                  trailing: TextButton(
                    onPressed: () => _open(context, const AppointmentsScreen()),
                    child: const Text(
                      'View all',
                      style: TextStyle(
                        color: AppColors.teal,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                _buildUpcomingAppointment(),
                const SizedBox(height: 22),
                _sectionTitle(
                  'Recent reports',
                  'Your latest saved health records',
                  trailing: TextButton(
                    onPressed: () => _open(context, const ReportsScreen()),
                    child: const Text(
                      'See all',
                      style: TextStyle(
                        color: AppColors.teal,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                _buildRecentReports(),
                const SizedBox(height: 20),
                _buildEmergencyCard(
                  bloodGroup: (profile['bloodGroup'] ?? 'Not set').toString(),
                  emergencyContact: (profile['emergencyContact'] ?? '')
                      .toString(),
                  allergies: (profile['allergies'] ?? '').toString(),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, String name) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_greeting()},',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                _firstName(name),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.dark,
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Your personal health vault',
                style: TextStyle(color: AppColors.muted, fontSize: 11),
              ),
            ],
          ),
        ),
        _headerIcon(Icons.notifications_none_rounded, () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('You are all caught up.')),
          );
        }),
        const SizedBox(width: 8),
        _headerIcon(
          Icons.settings_outlined,
          () => _open(context, const ProfileScreen()),
        ),
        const SizedBox(width: 9),
        InkWell(
          onTap: () => _open(context, const ProfileScreen()),
          borderRadius: BorderRadius.circular(30),
          child: Container(
            height: 42,
            width: 42,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.teal,
              shape: BoxShape.circle,
            ),
            child: Text(
              _initials(name),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _headerIcon(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.white,
      shape: CircleBorder(side: BorderSide(color: AppColors.border)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          height: 39,
          width: 39,
          child: Icon(icon, color: AppColors.dark, size: 19),
        ),
      ),
    );
  }

  Widget _buildStats() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _reportService.getReports(),
      builder: (context, reportSnapshot) {
        final reports = reportSnapshot.data?.docs ?? [];
        final now = DateTime.now();
        final monthCount = reports.where((doc) {
          final date = _date(doc.data()['createdAt']);
          return date != null &&
              date.year == now.year &&
              date.month == now.month;
        }).length;
        final categories = reports
            .map((doc) => (doc.data()['category'] ?? 'General').toString())
            .toSet()
            .length;

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _appointmentService.getAppointments(),
          builder: (context, appointmentSnapshot) {
            final appointments = appointmentSnapshot.data?.docs ?? [];
            final upcoming = appointments.where((doc) {
              final data = doc.data();
              final date = _date(data['dateTime']);
              return (data['status'] ?? 'Upcoming').toString().toLowerCase() ==
                      'upcoming' &&
                  date != null &&
                  date.isAfter(now);
            }).length;

            return GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 11,
              mainAxisSpacing: 11,
              childAspectRatio: 2.25,
              children: [
                _statTile(
                  Icons.folder_copy_outlined,
                  '${reports.length}',
                  'My reports',
                ),
                _statTile(
                  Icons.calendar_month_outlined,
                  '$upcoming',
                  'Upcoming visits',
                ),
                _statTile(
                  Icons.insert_chart_outlined_rounded,
                  '$monthCount',
                  'Added this month',
                ),
                _statTile(
                  Icons.category_outlined,
                  '$categories',
                  'Record categories',
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _statTile(IconData icon, String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            height: 36,
            width: 36,
            decoration: BoxDecoration(
              color: AppColors.pale,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: AppColors.teal, size: 19),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.dark,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    height: 1.0,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUploadButton(BuildContext context) {
    return Material(
      color: AppColors.teal,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () => _open(context, const UploadScreen()),
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              const Icon(
                Icons.cloud_upload_outlined,
                color: Colors.white,
                size: 23,
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Upload a report',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Add a medical document to your vault',
                      style: TextStyle(color: Colors.white70, fontSize: 10),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_rounded,
                color: Colors.white,
                size: 19,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMedicationNote() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: const Row(
        children: [
          Icon(Icons.medication_outlined, color: AppColors.teal, size: 19),
          SizedBox(width: 9),
          Expanded(
            child: Text(
              'Keep your health information organized and up to date.',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 11,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title, String subtitle, {Widget? trailing}) {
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
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(color: AppColors.muted, fontSize: 11),
              ),
            ],
          ),
        ),
        if (trailing != null) trailing,
      ],
    );
  }

  Widget _buildShortcuts(BuildContext context) {
    final actions = <_HomeAction>[
      _HomeAction(
        Icons.folder_open_outlined,
        'My reports',
        'View saved records',
        () => _open(context, const ReportsScreen()),
      ),
      _HomeAction(
        Icons.calendar_month_outlined,
        'Appointments',
        'Manage visits',
        () => _open(context, const AppointmentsScreen()),
      ),
      _HomeAction(
        Icons.auto_awesome_outlined,
        'Health insights',
        'Ask your AI assistant',
        () => _open(context, const AIAssistantScreen()),
      ),
      _HomeAction(
        Icons.person_outline_rounded,
        'My profile',
        'Personal health details',
        () => _open(context, const ProfileScreen()),
      ),
    ];

    return GridView.builder(
      itemCount: actions.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        mainAxisExtent: 76,
      ),
      itemBuilder: (context, index) {
        final action = actions[index];
        return Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: action.onTap,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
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
                    child: Icon(action.icon, color: AppColors.teal, size: 20),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          action.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.dark,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          action.subtitle,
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
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildUpcomingAppointment() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _appointmentService.getAppointments(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _loadingCard();
        }
        if (snapshot.hasError) {
          return _messageCard(
            Icons.cloud_off_outlined,
            'Appointments could not be loaded.',
          );
        }
        final now = DateTime.now();
        final docs =
            (snapshot.data?.docs ?? []).where((doc) {
              final data = doc.data();
              final date = _date(data['dateTime']);
              return (data['status'] ?? 'Upcoming').toString().toLowerCase() ==
                      'upcoming' &&
                  date != null &&
                  date.isAfter(now);
            }).toList()..sort(
              (a, b) =>
                  _date(a.data()['dateTime'])!
                      .compareTo(_date(b.data()['dateTime'])!),
            );

        if (docs.isEmpty) {
          return _messageCard(
            Icons.event_available_outlined,
            'No upcoming visits. Add an appointment when you need one.',
          );
        }

        final data = docs.first.data();
        final date = _date(data['dateTime'])!;
        final time = TimeOfDay.fromDateTime(date).format(context);
        return Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                height: 43,
                width: 43,
                decoration: BoxDecoration(
                  color: AppColors.pale,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.medical_services_outlined,
                  color: AppColors.teal,
                ),
              ),
              const SizedBox(width: 11),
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
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${(data['specialty'] ?? 'Appointment').toString()}  •  ${date.day}/${date.month}/${date.year} at $time',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRecentReports() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _reportService.getReports(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting)
          return _loadingCard();
        if (snapshot.hasError) {
          return _messageCard(
            Icons.cloud_off_outlined,
            'Reports could not be loaded.',
          );
        }
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return _messageCard(
            Icons.description_outlined,
            'No reports yet. Upload your first medical record.',
          );
        }
        return Column(
          children: docs.take(2).map((doc) {
            final data = doc.data();
            final fileName = (data['fileName'] ?? 'Medical report').toString();
            final category = (data['category'] ?? 'General').toString();
            final isPdf =
                (data['fileType'] ?? '').toString().toLowerCase().contains(
                  'pdf',
                ) ||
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
                    height: 37,
                    width: 37,
                    decoration: BoxDecoration(
                      color: AppColors.pale,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isPdf
                          ? Icons.picture_as_pdf_outlined
                          : Icons.image_outlined,
                      color: AppColors.teal,
                      size: 19,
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
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          category,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.muted,
                    size: 19,
                  ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildEmergencyCard({
    required String bloodGroup,
    required String emergencyContact,
    required String allergies,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8F7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF2D8D5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.health_and_safety_outlined,
                color: AppColors.red,
                size: 19,
              ),
              SizedBox(width: 8),
              Text(
                'Emergency information',
                style: TextStyle(
                  color: AppColors.dark,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          _emergencyRow('Blood group', bloodGroup),
          _emergencyRow(
            'Emergency contact',
            emergencyContact.isEmpty ? 'Not added' : emergencyContact,
          ),
          _emergencyRow(
            'Allergies',
            allergies.isEmpty ? 'Not added' : allergies,
          ),
        ],
      ),
    );
  }

  Widget _emergencyRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: AppColors.muted, fontSize: 10),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.dark,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _messageCard(IconData icon, String message) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.teal, size: 21),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 11,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _loadingCard() {
    return Container(
      height: 66,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: const Center(
        child: SizedBox(
          height: 19,
          width: 19,
          child: CircularProgressIndicator(
            color: AppColors.teal,
            strokeWidth: 2,
          ),
        ),
      ),
    );
  }
}

class _HomeAction {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _HomeAction(this.icon, this.title, this.subtitle, this.onTap);
}
