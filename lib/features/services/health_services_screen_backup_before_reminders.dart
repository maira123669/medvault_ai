import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';

class _ServiceInfo {
  final String type;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final List<_FieldInfo> fields;

  const _ServiceInfo({
    required this.type,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.fields,
  });
}

class _FieldInfo {
  final String key;
  final String label;
  final String hint;

  const _FieldInfo(this.key, this.label, this.hint);
}

final List<_ServiceInfo> _services = [
  _ServiceInfo(
    type: 'nurse',
    title: 'Nursing Services',
    subtitle: 'Organize a home-care request',
    icon: Icons.medical_services_rounded,
    color: AppColors.teal,
    fields: const [
      _FieldInfo('care', 'Care required', 'Describe the care needed'),
      _FieldInfo('address', 'Home address', 'Enter the service address'),
      _FieldInfo('contact', 'Contact number', 'Enter a contact number'),
      _FieldInfo(
        'schedule',
        'Preferred date and time',
        'Example: 15 December, 10 AM',
      ),
    ],
  ),
  _ServiceInfo(
    type: 'ambulance',
    title: 'Ambulance Assistance',
    subtitle: 'Store pickup and destination details',
    icon: Icons.emergency_rounded,
    color: AppColors.red,
    fields: const [
      _FieldInfo('pickup', 'Pickup location', 'Enter pickup address'),
      _FieldInfo('destination', 'Destination', 'Enter destination'),
      _FieldInfo('contact', 'Contact number', 'Enter a contact number'),
      _FieldInfo('notes', 'Additional information', 'Optional information'),
    ],
  ),
  _ServiceInfo(
    type: 'medicine',
    title: 'Medicine Reminders',
    subtitle: 'Organize your medicine schedule',
    icon: Icons.medication_rounded,
    color: Colors.orange,
    fields: const [
      _FieldInfo('medicine', 'Medicine name', 'Enter the medicine name'),
      _FieldInfo(
        'instructions',
        'Instructions',
        'Enter instructions from the label or clinician',
      ),
      _FieldInfo(
        'schedule',
        'Reminder schedule',
        'Example: Every day at 8:00 AM',
      ),
    ],
  ),
  _ServiceInfo(
    type: 'health_measurement',
    title: 'Health Tracker',
    subtitle: 'Record and review measurements',
    icon: Icons.monitor_heart_rounded,
    color: AppColors.darkTeal,
    fields: const [
      _FieldInfo(
        'metric',
        'Measurement',
        'Example: Blood pressure, pulse, temperature',
      ),
      _FieldInfo('value', 'Value', 'Enter the measured value'),
      _FieldInfo('unit', 'Unit', 'Example: mmHg, bpm, Â°C, kg'),
      _FieldInfo('date', 'Measurement date', 'Enter the date'),
      _FieldInfo('notes', 'Notes', 'Optional notes'),
    ],
  ),
];

class HealthServicesScreen extends StatelessWidget {
  const HealthServicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Health Services')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'Healthcare support',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w900,
              color: AppColors.dark,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Manage care requests, medicine schedules and health records.',
            style: TextStyle(color: AppColors.muted, height: 1.5),
          ),
          const SizedBox(height: 22),
          ..._services.map(
            (service) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _ServiceCard(
                service: service,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => _ServiceRecordsScreen(service: service),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: AppColors.emergencyBg,
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, color: AppColors.red),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Emergency safety: MedVault AI does not dispatch '
                      'ambulances. For an urgent emergency, contact local '
                      'emergency services directly. A saved request is not '
                      'a confirmed booking.',
                      style: TextStyle(height: 1.5),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  final _ServiceInfo service;
  final VoidCallback onTap;

  const _ServiceCard({required this.service, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: Color(0xFFE3ECE8)),
      ),
      child: ListTile(
        minVerticalPadding: 17,
        contentPadding: const EdgeInsets.symmetric(horizontal: 17, vertical: 9),
        leading: CircleAvatar(
          radius: 27,
          backgroundColor: service.color.withValues(alpha: 0.12),
          child: Icon(service.icon, color: service.color, size: 27),
        ),
        title: Text(
          service.title,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: AppColors.dark,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(service.subtitle),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}

class _ServiceRecordsScreen extends StatefulWidget {
  final _ServiceInfo service;

  const _ServiceRecordsScreen({required this.service});

  @override
  State<_ServiceRecordsScreen> createState() => _ServiceRecordsScreenState();
}

class _ServiceRecordsScreenState extends State<_ServiceRecordsScreen> {
  User? get _user => FirebaseAuth.instance.currentUser;

  CollectionReference<Map<String, dynamic>> get _collection => FirebaseFirestore
      .instance
      .collection('users')
      .doc(_user!.uid)
      .collection('healthServices');

  Future<void> _editRecord({
    String? documentId,
    Map<String, dynamic>? oldData,
  }) async {
    final controllers = <String, TextEditingController>{
      for (final field in widget.service.fields)
        field.key: TextEditingController(
          text: oldData?[field.key]?.toString() ?? '',
        ),
    };

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          documentId == null ? 'Add ${widget.service.title}' : 'Edit record',
        ),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ...widget.service.fields.map(
                  (field) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: TextField(
                      controller: controllers[field.key],
                      maxLines:
                          field.key == 'notes' ||
                              field.key == 'care' ||
                              field.key == 'instructions'
                          ? 3
                          : 1,
                      decoration: InputDecoration(
                        labelText: field.label,
                        hintText: field.hint,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final values = <String, String>{
                for (final entry in controllers.entries)
                  entry.key: entry.value.text.trim(),
              };

              final requiredKeys = widget.service.fields
                  .where((field) => field.key != 'notes')
                  .map((field) => field.key);

              if (requiredKeys.any((key) => values[key]!.isEmpty)) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please complete all required fields.'),
                  ),
                );
                return;
              }

              Navigator.pop(dialogContext, values);
            },
            child: const Text('Save record'),
          ),
        ],
      ),
    );

    for (final controller in controllers.values) {
      controller.dispose();
    }

    if (result == null || !mounted) return;

    final user = _user;
    if (user == null) return;

    try {
      final payload = <String, dynamic>{
        ...result,
        'type': widget.service.type,
        'title': widget.service.title,
        'updatedAt': FieldValue.serverTimestamp(),
        'status': widget.service.type == 'ambulance'
            ? 'pending_provider_confirmation'
            : 'saved',
      };

      if (documentId == null) {
        payload['createdAt'] = FieldValue.serverTimestamp();
        await _collection.add(payload);
      } else {
        await _collection.doc(documentId).update(payload);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Record saved successfully.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not save record: $error')));
    }
  }

  Future<void> _callRescue1122() async {
    final uri = Uri(scheme: 'tel', path: '1122');

    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);

      if (!mounted) return;

      if (!opened) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not open the phone dialler. Please dial 1122 directly.',
            ),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not open the phone dialler. Please dial 1122 directly.',
          ),
        ),
      );
    }
  }

  Widget _ambulanceEmergencyCard() {
    return Card(
      color: const Color(0xFFFFF3F2),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFFF2D6D3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.emergency_rounded, color: AppColors.red, size: 27),
                SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Emergency ambulance',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.dark,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Rescue 1122',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: AppColors.red,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'For an urgent emergency, contact Rescue 1122 directly. '
              'Do not wait to fill in an app form.',
              style: TextStyle(height: 1.45),
            ),
            const SizedBox(height: 15),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _callRescue1122,
                icon: const Icon(Icons.call_rounded),
                label: const Text('Call Rescue 1122'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.red,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'This opens your phone dialler. Review and confirm the call. '
              'MedVault AI does not dispatch an ambulance.',
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteRecord(String documentId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete record?'),
        content: const Text(
          'This record will be permanently deleted from your account.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _collection.doc(documentId).delete();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Record deleted.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete record: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.service;
    final user = _user;

    return Scaffold(
      appBar: AppBar(title: Text(service.title)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: user == null ? null : () => _editRecord(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add record'),
      ),
      body: user == null
          ? const Center(child: Text('Please log in to use this feature.'))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _collection
                  .where('type', isEqualTo: service.type)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Unable to load records. Please try again.'),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final documents = snapshot.data?.docs.toList() ?? [];

                documents.sort((a, b) {
                  final aDate = a.data()['createdAt'];
                  final bDate = b.data()['createdAt'];
                  final aTime = aDate is Timestamp
                      ? aDate.millisecondsSinceEpoch
                      : 0;
                  final bTime = bDate is Timestamp
                      ? bDate.millisecondsSinceEpoch
                      : 0;
                  return bTime.compareTo(aTime);
                });

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 100),
                  children: [
                    if (service.type == 'ambulance') _ambulanceEmergencyCard(),
                    if (service.type == 'ambulance') const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(17),
                      decoration: BoxDecoration(
                        color: service.color.withValues(alpha: 0.09),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 25,
                            backgroundColor: Colors.white,
                            child: Icon(service.icon, color: service.color),
                          ),
                          const SizedBox(width: 13),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  service.title,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.dark,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${documents.length} saved record(s)',
                                  style: const TextStyle(
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'YOUR RECORDS',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (documents.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFE3ECE8)),
                        ),
                        child: const Column(
                          children: [
                            Icon(
                              Icons.folder_open_rounded,
                              size: 43,
                              color: AppColors.muted,
                            ),
                            SizedBox(height: 10),
                            Text(
                              'No records yet',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 17,
                              ),
                            ),
                            SizedBox(height: 5),
                            Text(
                              'Tap Add record to save your first entry.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppColors.muted),
                            ),
                          ],
                        ),
                      ),
                    ...documents.map((document) {
                      final data = document.data();
                      final visibleFields = service.fields.where(
                        (field) =>
                            (data[field.key]?.toString().trim().isNotEmpty ??
                            false),
                      );

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(17),
                          side: const BorderSide(color: Color(0xFFE3ECE8)),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(15),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      service.title,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.dark,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Edit',
                                    onPressed: () => _editRecord(
                                      documentId: document.id,
                                      oldData: data,
                                    ),
                                    icon: const Icon(Icons.edit_outlined),
                                  ),
                                  IconButton(
                                    tooltip: 'Delete',
                                    onPressed: () => _deleteRecord(document.id),
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      color: AppColors.red,
                                    ),
                                  ),
                                ],
                              ),
                              if (service.type == 'ambulance')
                                const Padding(
                                  padding: EdgeInsets.only(bottom: 8),
                                  child: Text(
                                    'Saved â€” provider confirmation required',
                                    style: TextStyle(
                                      color: AppColors.red,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ...visibleFields.map(
                                (field) => Padding(
                                  padding: const EdgeInsets.only(top: 7),
                                  child: Text.rich(
                                    TextSpan(
                                      children: [
                                        TextSpan(
                                          text: '${field.label}: ',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        TextSpan(
                                          text: data[field.key].toString(),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                );
              },
            ),
    );
  }
}
