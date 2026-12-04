
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/appointment_service.dart';
import 'add_appointment_screen.dart';

class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  final AppointmentService _appointmentService = AppointmentService();

  String _selectedFilter = 'Upcoming';
  String? _processingId;

  final List<String> _filters = [
    'Upcoming',
    'Completed',
    'Cancelled',
    'All',
  ];

  DateTime? _appointmentDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  String _formatDate(dynamic value) {
    final date = _appointmentDate(value);
    if (date == null) return 'Date unavailable';
    return DateFormat('dd MMM yyyy').format(date.toLocal());
  }

  String _formatTime(dynamic value) {
    final date = _appointmentDate(value);
    if (date == null) return 'Time unavailable';
    return DateFormat('hh:mm a').format(date.toLocal());
  }

  List<QueryDocumentSnapshot<Map<String, dynamic>>> _filterAppointments(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
      ) {
    final now = DateTime.now();

    return docs.where((doc) {
      final data = doc.data();
      final status = (data['status'] ?? 'Upcoming').toString();
      final date = _appointmentDate(data['dateTime']);

      switch (_selectedFilter) {
        case 'Upcoming':
          return status == 'Upcoming' &&
              date != null &&
              !date.isBefore(now);
        case 'Completed':
          return status == 'Completed' ||
              (status == 'Upcoming' &&
                  date != null &&
                  date.isBefore(now));
        case 'Cancelled':
          return status == 'Cancelled';
        default:
          return true;
      }
    }).toList();
  }

  Future<void> _addAppointment() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const AddAppointmentScreen(),
      ),
    );
  }

  Future<void> _editAppointment(
      Map<String, dynamic> data,
      ) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddAppointmentScreen(
          initialData: data,
        ),
      ),
    );
  }

  Future<void> _cancelAppointment(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel appointment?'),
        content: const Text(
          'Are you sure you want to cancel this appointment?',
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep appointment'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.red,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cancel appointment'),
          ),
        ],
      ),
    );

    if (confirmed != true || _processingId != null) return;

    setState(() => _processingId = id);

    try {
      await _appointmentService.cancelAppointment(id);
      _showMessage('Appointment cancelled.');
    } catch (e) {
      _showMessage('Unable to cancel appointment.', error: true);
    } finally {
      if (mounted) setState(() => _processingId = null);
    }
  }

  Future<void> _deleteAppointment(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete appointment?'),
        content: const Text(
          'This appointment will be permanently removed from your list.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.red,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || _processingId != null) return;

    setState(() => _processingId = id);

    try {
      await _appointmentService.deleteAppointment(id);
      _showMessage('Appointment deleted.');
    } catch (e) {
      _showMessage('Unable to delete appointment.', error: true);
    } finally {
      if (mounted) setState(() => _processingId = null);
    }
  }

  void _showMessage(String message, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? AppColors.red : AppColors.dark,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: StreamBuilder<
                  QuerySnapshot<Map<String, dynamic>>>(
                stream: _appointmentService.getAppointments(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.teal,
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return _buildError();
                  }

                  final allDocs = snapshot.data?.docs ?? [];
                  final filtered = _filterAppointments(allDocs);

                  return Column(
                    children: [
                      _buildStatistics(allDocs),
                      _buildFilters(),
                      Expanded(
                        child: filtered.isEmpty
                            ? _buildEmptyState()
                            : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            20,
                            12,
                            20,
                            110,
                          ),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                          const SizedBox(height: 13),
                          itemBuilder: (context, index) {
                            final doc = filtered[index];
                            return _buildAppointmentCard(
                              doc.id,
                              doc.data(),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addAppointment,
        backgroundColor: AppColors.teal,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Book Appointment',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: Row(
        children: [
          Container(
            height: 46,
            width: 46,
            decoration: BoxDecoration(
              color: AppColors.pale,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.calendar_month_rounded,
              color: AppColors.teal,
              size: 25,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Appointments',
                  style: TextStyle(
                    color: AppColors.dark,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Manage your healthcare visits',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatistics(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
      ) {
    final now = DateTime.now();

    final upcoming = docs.where((doc) {
      final data = doc.data();
      final date = _appointmentDate(data['dateTime']);
      return data['status'] == 'Upcoming' &&
          date != null &&
          !date.isBefore(now);
    }).length;

    final cancelled = docs.where((doc) {
      return doc.data()['status'] == 'Cancelled';
    }).length;

    final total = docs.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
      child: Row(
        children: [
          Expanded(
            child: _statCard(
              'Upcoming',
              upcoming.toString(),
              Icons.event_available_rounded,
              AppColors.teal,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _statCard(
              'Total',
              total.toString(),
              Icons.calendar_today_rounded,
              const Color(0xFF7185A5),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _statCard(
              'Cancelled',
              cancelled.toString(),
              Icons.event_busy_rounded,
              AppColors.red,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard(
      String label,
      String value,
      IconData icon,
      Color color,
      ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 14,
        horizontal: 10,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 21),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.dark,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return SizedBox(
      height: 46,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: _filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final filter = _filters[index];
          final selected = filter == _selectedFilter;

          return ChoiceChip(
            label: Text(filter),
            selected: selected,
            onSelected: (_) {
              setState(() => _selectedFilter = filter);
            },
            selectedColor: AppColors.teal,
            backgroundColor: Colors.white,
            side: BorderSide(
              color: selected ? AppColors.teal : AppColors.border,
            ),
            labelStyle: TextStyle(
              color: selected ? Colors.white : AppColors.dark,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
            showCheckmark: false,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAppointmentCard(
      String id,
      Map<String, dynamic> data,
      ) {
    final doctor = (data['doctorName'] ?? 'Doctor').toString();
    final specialty = (data['specialty'] ?? 'General').toString();
    final location = (data['location'] ?? 'Location not provided').toString();
    final status = (data['status'] ?? 'Upcoming').toString();
    final date = data['dateTime'];
    final isProcessing = _processingId == id;

    final statusColor = status == 'Cancelled'
        ? AppColors.red
        : status == 'Completed'
        ? AppColors.teal
        : const Color(0xFFB17B28);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 47,
                width: 47,
                decoration: BoxDecoration(
                  color: AppColors.pale,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.medical_services_outlined,
                  color: AppColors.teal,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doctor,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.dark,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      specialty,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 13),
          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                color: AppColors.teal,
                size: 15,
              ),
              const SizedBox(width: 7),
              Text(
                _formatDate(date),
                style: const TextStyle(
                  color: AppColors.dark,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 15),
              const Icon(
                Icons.access_time_rounded,
                color: AppColors.teal,
                size: 16,
              ),
              const SizedBox(width: 5),
              Text(
                _formatTime(date),
                style: const TextStyle(
                  color: AppColors.dark,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                color: AppColors.muted,
                size: 16,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  location,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          if ((data['notes'] ?? '').toString().trim().isNotEmpty) ...[
            const SizedBox(height: 9),
            Text(
              'Note: ${data['notes']}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 11,
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 7),
          if (isProcessing)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(8),
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.teal,
                ),
              ),
            )
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (status == 'Upcoming') ...[
                  TextButton.icon(
                    onPressed: () => _editAppointment(data),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Edit'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.teal,
                    ),
                  ),
                  TextButton(
                    onPressed: () => _cancelAppointment(id),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.red,
                    ),
                    child: const Text('Cancel'),
                  ),
                ],
                if (status == 'Cancelled' || status == 'Completed')
                  TextButton.icon(
                    onPressed: () => _deleteAppointment(id),
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 16,
                    ),
                    label: const Text('Delete'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.red,
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    final isUpcoming = _selectedFilter == 'Upcoming';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 95,
              width: 95,
              decoration: const BoxDecoration(
                color: AppColors.pale,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.calendar_month_rounded,
                color: AppColors.teal,
                size: 45,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              isUpcoming
                  ? 'No upcoming appointments'
                  : 'No $_selectedFilter appointments',
              style: const TextStyle(
                color: AppColors.dark,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your appointment schedule will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 12,
              ),
            ),
            if (isUpcoming) ...[
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: _addAppointment,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add appointment'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.teal,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              color: AppColors.muted,
              size: 48,
            ),
            const SizedBox(height: 12),
            const Text(
              'Could not load appointments',
              style: TextStyle(
                color: AppColors.dark,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => setState(() {}),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.teal,
              ),
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
