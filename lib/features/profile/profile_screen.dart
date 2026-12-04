import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/auth_service.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  String valueOf(Map<String, dynamic> data, String key, [String fallback = 'Not added']) {
    final value = data[key];
    if (value == null || value.toString().trim().isEmpty) {
      return fallback;
    }
    return value.toString();
  }

  Future<void> editFields(
    BuildContext context,
    String uid,
    Map<String, dynamic> current,
    List<Map<String, String>> fields,
  ) async {
    final controllers = <String, TextEditingController>{};

    for (final field in fields) {
      final key = field['key']!;
      controllers[key] = TextEditingController(
        text: current[key]?.toString() ?? '',
      );
    }

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit Information'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: fields.map((field) {
              final key = field['key']!;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextField(
                  controller: controllers[key],
                  decoration: InputDecoration(
                    labelText: field['label'],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(
                dialogContext,
                {
                  for (final entry in controllers.entries)
                    entry.key: entry.value.text.trim(),
                },
              );
            },
            style: FilledButton.styleFrom(backgroundColor: AppColors.teal),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    for (final controller in controllers.values) {
      controller.dispose();
    }

    if (result == null) return;

    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        ...result,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (result['name']?.isNotEmpty == true) {
        await FirebaseAuth.instance.currentUser?.updateDisplayName(result['name']);
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update profile: $e')),
        );
      }
    }
  }

  Future<void> logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('Are you sure you want to log out of MedVault AI?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await AuthService().logout();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Logout failed: $e')),
        );
      }
    }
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
      builder: (context, snapshot) {
        final data = snapshot.data?.data() ?? {};

        final name = valueOf(
          data,
          'name',
          user.displayName?.trim().isNotEmpty == true
              ? user.displayName!
              : user.email?.split('@').first ?? 'MedVault User',
        );

        final email = user.email ?? 'No email available';
        final initial = name.isNotEmpty ? name[0].toUpperCase() : 'M';

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'My Profile',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: AppColors.dark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Your personal and medical health information.',
                    style: TextStyle(color: AppColors.muted, fontSize: 13),
                  ),
                  const SizedBox(height: 20),

                  // IDENTITY CARD
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.border),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.dark.withValues(alpha: 0.04),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 40,
                          backgroundColor: AppColors.pale,
                          child: Text(
                            initial,
                            style: const TextStyle(
                              color: AppColors.teal,
                              fontSize: 30,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          name,
                          style: const TextStyle(
                            color: AppColors.dark,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          email,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          onPressed: () => editFields(
                            context,
                            user.uid,
                            data,
                            [
                              {'key': 'name', 'label': 'Full name'},
                              {'key': 'city', 'label': 'City'},
                            ],
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: const Text('Edit Profile'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.teal,
                            side: const BorderSide(color: AppColors.teal),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                  const Text(
                    'Personal Information',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.dark),
                  ),
                  const SizedBox(height: 10),
                  _infoCard('Full Name: $name', Icons.person_outline, () {
                    editFields(context, user.uid, data, [{'key': 'name', 'label': 'Full name'}]);
                  }),
                  _infoCard('City: ${valueOf(data, 'city')}', Icons.location_city_outlined, () {
                    editFields(context, user.uid, data, [{'key': 'city', 'label': 'City'}]);
                  }),

                  const SizedBox(height: 22),
                  const Text(
                    'Medical Information',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.dark),
                  ),
                  const SizedBox(height: 10),
                  _infoCard('Blood Group: ${valueOf(data, 'bloodGroup')}', Icons.bloodtype_outlined, () {
                    editFields(context, user.uid, data, [{'key': 'bloodGroup', 'label': 'Blood group'}]);
                  }),
                  _infoCard('Allergies: ${valueOf(data, 'allergies')}', Icons.warning_amber_outlined, () {
                    editFields(context, user.uid, data, [{'key': 'allergies', 'label': 'Allergies'}]);
                  }),
                  _infoCard('Chronic Conditions: ${valueOf(data, 'conditions')}', Icons.medical_information_outlined, () {
                    editFields(context, user.uid, data, [{'key': 'conditions', 'label': 'Chronic conditions'}]);
                  }),

                  const SizedBox(height: 22),
                  const Text(
                    'Emergency Contact',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.dark),
                  ),
                  const SizedBox(height: 10),
                  _infoCard('Contact: ${valueOf(data, 'emergencyContact')}', Icons.contact_phone_outlined, () {
                    editFields(context, user.uid, data, [{'key': 'emergencyContact', 'label': 'Contact name and phone'}]);
                  }),

                  const SizedBox(height: 24),
                  const Text(
                    'Medical Emergency Card',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.dark),
                  ),
                  const SizedBox(height: 10),
                  EmergencyCard(uid: user.uid),

                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton.icon(
                      onPressed: () => logout(context),
                      icon: const Icon(Icons.logout, color: AppColors.red),
                      label: const Text(
                        'Log Out',
                        style: TextStyle(
                          color: AppColors.red,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.red),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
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

  Widget _infoCard(String title, IconData icon, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.pale,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.teal, size: 20),
        ),
        title: Text(
          title,
          style: const TextStyle(color: AppColors.dark, fontWeight: FontWeight.w600, fontSize: 13),
        ),
        trailing: const Icon(Icons.edit_outlined, color: AppColors.muted, size: 18),
      ),
    );
  }
}

class EmergencyCard extends StatelessWidget {
  final String uid;

  const EmergencyCard({super.key, required this.uid});

  String field(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value == null || value.toString().trim().isEmpty) {
      return 'Not added';
    }
    return value.toString();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data() ?? {};

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.emergencyBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.emergencyBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.emergency, color: AppColors.red, size: 24),
                  SizedBox(width: 8),
                  Text(
                    'MEDICAL EMERGENCY CARD',
                    style: TextStyle(
                      color: AppColors.red,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                field(data, 'name'),
                style: const TextStyle(
                  color: AppColors.dark,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Divider(height: 22),
              _row('Blood Group', field(data, 'bloodGroup')),
              _row('Allergies', field(data, 'allergies')),
              _row('Conditions', field(data, 'conditions')),
              _row('Emergency Contact', field(data, 'emergencyContact')),
            ],
          ),
        );
      },
    );
  }

  Widget _row(String label, String val) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              val,
              style: const TextStyle(
                color: AppColors.dark,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
