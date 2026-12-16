import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';

class HealthServicesScreen extends StatelessWidget {
  const HealthServicesScreen({super.key});

  Future<void> _addRecord(
    BuildContext context,
    String type,
    String title,
    String hint,
  ) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    final controller = TextEditingController();

    final details = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: hint,
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext, controller.text.trim());
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (details == null || details.isEmpty || !context.mounted) return;

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('healthServices')
          .add({
        'type': type,
        'details': details,
        'status': type == 'ambulance'
            ? 'pending_provider_confirmation'
            : 'saved',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Information saved successfully.')),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save information: $e')),
      );
    }
  }

  Widget _serviceCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(14),
        leading: CircleAvatar(
          radius: 25,
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(icon, color: color),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: AppColors.dark,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(subtitle),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }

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
              fontSize: 23,
              fontWeight: FontWeight.w900,
              color: AppColors.dark,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Manage your healthcare requests and health information.',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 20),

          _serviceCard(
            context,
            icon: Icons.medical_services_rounded,
            title: 'Nursing Services',
            subtitle: 'Save a home nursing care request',
            color: AppColors.teal,
            onTap: () => _addRecord(
              context,
              'nurse',
              'Nursing Care Request',
              'Describe the care needed and preferred schedule.',
            ),
          ),

          _serviceCard(
            context,
            icon: Icons.emergency_rounded,
            title: 'Ambulance Assistance',
            subtitle: 'Save pickup and emergency details',
            color: AppColors.red,
            onTap: () => _addRecord(
              context,
              'ambulance',
              'Ambulance Assistance Request',
              'Enter pickup address and contact details.',
            ),
          ),

          _serviceCard(
            context,
            icon: Icons.medication_rounded,
            title: 'Medicine Reminders',
            subtitle: 'Save medicine and schedule information',
            color: Colors.orange,
            onTap: () => _addRecord(
              context,
              'medicine',
              'Medicine Schedule',
              'Enter medicine name, dose as prescribed, and schedule.',
            ),
          ),

          _serviceCard(
            context,
            icon: Icons.monitor_heart_rounded,
            title: 'Health Tracker',
            subtitle: 'Record a health measurement',
            color: AppColors.darkTeal,
            onTap: () => _addRecord(
              context,
              'health_measurement',
              'Health Measurement',
              'Enter measurement type, value, unit and date.',
            ),
          ),

          const SizedBox(height: 20),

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
                      'Emergency safety: this app does not dispatch an '
                      'ambulance. For an urgent emergency, contact local '
                      'emergency services directly. Saved requests need '
                      'provider confirmation.',
                      style: TextStyle(height: 1.4),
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
