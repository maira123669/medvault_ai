import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/report_service.dart';
import '../../core/services/appointment_service.dart';
import '../../core/widgets/app_logo.dart';
import '../navigation/main_navigation.dart';
import '../reports/upload_screen.dart';
import '../appointments/add_appointment_screen.dart';
import '../profile/profile_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  String _firstName(User user, Map<String, dynamic> data) {
    final savedName = (data['name'] ?? '').toString().trim();
    final authName = (user.displayName ?? '').trim();
    final emailName = user.email?.split('@').first ?? 'User';

    final name = savedName.isNotEmpty
        ? savedName
        : authName.isNotEmpty
            ? authName
            : emailName;

    return name.split(RegExp(r'\s+')).first;
  }

  String _currentDate() {
    return DateFormat('EEEE, d MMMM yyyy').format(DateTime.now());
  }

  void _showComingSoon(BuildContext context, String title, IconData icon) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: Icon(icon, color: AppColors.teal, size: 36),
        title: Text(title),
        content: const Text('This feature is planned for an upcoming update.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close', style: TextStyle(color: AppColors.teal)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Please log in again.')),
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots(),
      builder: (context, profileSnapshot) {
        final profileData = profileSnapshot.data?.data() ?? {};
        final name = _firstName(user, profileData);

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: Column(
              children: [
                // HEADER BAR
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 16, 18, 16),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(bottom: BorderSide(color: AppColors.border)),
                  ),
                  child: Row(
                    children: [
                      const MedVaultLogo(size: 38, logoColor: AppColors.teal, showFrame: false),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Assalam-o-Alaikum',
                              style: TextStyle(color: AppColors.muted, fontSize: 12),
                            ),
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.dark,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.notifications_none_rounded, color: AppColors.dark),
                        onPressed: () => _showComingSoon(context, 'Notifications', Icons.notifications_none_rounded),
                      ),
                      InkWell(
                        onTap: () => goToTab(context, 4),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: 38,
                          height: 38,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.pale,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.teal.withValues(alpha: 0.4)),
                          ),
                          child: Text(
                            name.isNotEmpty ? name[0].toUpperCase() : 'M',
                            style: const TextStyle(
                              color: AppColors.teal,
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // DASHBOARD BODY
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // DATE & MEMBER BANNER
                        Row(
                          children: [
                            Text(
                              _currentDate(),
                              style: const TextStyle(color: AppColors.muted, fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color: AppColors.pale,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.teal),
                              ),
                              child: const Row(
                                children: [
                                  Icon(Icons.person, color: AppColors.teal, size: 14),
                                  SizedBox(width: 4),
                                  Text(
                                    'Self',
                                    style: TextStyle(color: AppColors.teal, fontSize: 11, fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        // HEALTH OVERVIEW STATS
                        const Text(
                          'Health Records Overview',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.dark),
                        ),
                        const SizedBox(height: 10),
                        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                          stream: ReportService().getReports(),
                          builder: (context, snapshot) {
                            final reports = snapshot.data?.docs ?? [];
                            final pdfCount = reports.where((doc) => (doc.data()['fileType'] ?? '').toString().toLowerCase() == 'pdf').length;
                            final imageCount = reports.where((doc) => ['png', 'jpg', 'jpeg'].contains((doc.data()['fileType'] ?? '').toString().toLowerCase())).length;

                            return Row(
                              children: [
                                Expanded(child: _statCard('Total Records', '${reports.length}', Icons.description_outlined)),
                                const SizedBox(width: 8),
                                Expanded(child: _statCard('PDF Reports', '$pdfCount', Icons.picture_as_pdf_outlined)),
                                const SizedBox(width: 8),
                                Expanded(child: _statCard('Images/Scans', '$imageCount', Icons.image_outlined)),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 20),

                        // QUICK ACTION TILES
                        Row(
                          children: [
                            Expanded(
                              child: _actionTile(
                                context,
                                title: 'Upload Report',
                                subtitle: 'Scan or add PDF',
                                icon: Icons.upload_file,
                                onTap: () {
                                  Navigator.push(context, MaterialPageRoute(builder: (_) => const UploadScreen()));
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _actionTile(
                                context,
                                title: 'Ask MedVault AI',
                                subtitle: 'Understand lab tests',
                                icon: Icons.auto_awesome,
                                onTap: () => goToTab(context, 2),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // UPCOMING APPOINTMENTS SECTION
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Upcoming Appointments',
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.dark),
                            ),
                            TextButton(
                              onPressed: () => goToTab(context, 3),
                              child: const Text('View All ›', style: TextStyle(color: AppColors.teal, fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                          stream: AppointmentService().getAppointments(),
                          builder: (context, snapshot) {
                            final docs = snapshot.data?.docs ?? [];
                            final upcoming = docs.where((d) => (d.data()['status'] ?? 'Upcoming') == 'Upcoming').toList();

                            if (upcoming.isEmpty) {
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
                                    const Icon(Icons.calendar_today_outlined, color: AppColors.teal),
                                    const SizedBox(width: 12),
                                    const Expanded(
                                      child: Text(
                                        'No upcoming doctor appointments.',
                                        style: TextStyle(color: AppColors.muted, fontSize: 13),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        Navigator.push(context, MaterialPageRoute(builder: (_) => const AddAppointmentScreen()));
                                      },
                                      child: const Text('+ Book'),
                                    ),
                                  ],
                                ),
                              );
                            }

                            final first = upcoming.first.data();
                            final doctor = first['doctorName'] ?? 'Doctor';
                            final specialty = first['specialty'] ?? 'Consultation';
                            DateTime dt = DateTime.now();
                            if (first['dateTime'] != null) {
                              dt = (first['dateTime'] as Timestamp).toDate();
                            }

                            return Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: AppColors.border),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.dark.withValues(alpha: 0.03),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: AppColors.pale,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: const Icon(Icons.medical_services_outlined, color: AppColors.teal, size: 24),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          doctor,
                                          style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.dark, fontSize: 15),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '$specialty • ${DateFormat('d MMM, h:mm a').format(dt)}',
                                          style: const TextStyle(color: AppColors.teal, fontSize: 12, fontWeight: FontWeight.w600),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.chevron_right, color: AppColors.muted),
                                    onPressed: () => goToTab(context, 3),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 20),

                        // RECENT REPORTS SECTION
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Recent Reports',
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.dark),
                            ),
                            TextButton(
                              onPressed: () => goToTab(context, 1),
                              child: const Text('See All ›', style: TextStyle(color: AppColors.teal, fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                          stream: ReportService().getReports(),
                          builder: (context, snapshot) {
                            final reports = snapshot.data?.docs ?? [];
                            if (reports.isEmpty) {
                              return Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: const Column(
                                  children: [
                                    Icon(Icons.folder_open_outlined, color: AppColors.teal, size: 36),
                                    SizedBox(height: 8),
                                    Text('No saved medical records yet.', style: TextStyle(color: AppColors.muted, fontSize: 13)),
                                  ],
                                ),
                              );
                            }

                            return Column(
                              children: reports.take(3).map((doc) {
                                final data = doc.data();
                                final reportName = (data['fileName'] ?? 'Medical Report').toString();
                                final type = (data['fileType'] ?? '').toString().toUpperCase();

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  child: ListTile(
                                    onTap: () => goToTab(context, 1),
                                    leading: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: AppColors.pale,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        type == 'PDF' ? Icons.picture_as_pdf_outlined : Icons.image_outlined,
                                        color: AppColors.teal,
                                      ),
                                    ),
                                    title: Text(
                                      reportName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.dark),
                                    ),
                                    subtitle: Text('$type • Saved in vault', style: const TextStyle(color: AppColors.muted, fontSize: 11)),
                                    trailing: const Icon(Icons.check_circle_outline, color: AppColors.teal, size: 20),
                                  ),
                                );
                              }).toList(),
                            );
                          },
                        ),
                        const SizedBox(height: 22),

                        // EMERGENCY CARD PREVIEW
                        const Text(
                          'Medical Emergency Card',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.dark),
                        ),
                        const SizedBox(height: 10),
                        EmergencyCard(uid: user.uid),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _statCard(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: AppColors.pale, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: AppColors.teal, size: 20),
          ),
          const SizedBox(height: 10),
          Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.dark)),
          const SizedBox(height: 2),
          Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 10, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _actionTile(BuildContext context, {required String title, required String subtitle, required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(color: AppColors.dark.withValues(alpha: 0.02), blurRadius: 8, offset: const Offset(0, 3)),
          ],
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.teal, size: 26),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.dark, fontSize: 13)),
                  Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
