import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

class EmergencyInformationPreviewScreen extends StatelessWidget {
  const EmergencyInformationPreviewScreen({super.key});

  static const Color _teal = Color(0xFF10988B);
  static const Color _dark = Color(0xFF173E3B);

  String _value(Map<String, dynamic> profile, String key) {
    final value = profile[key];
    if (value == null || value.toString().trim().isEmpty) {
      return 'Not added';
    }
    return value.toString().trim();
  }

  Widget _infoTile({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE5EFED)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _teal.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: _teal),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _dark,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  value,
                  style: TextStyle(
                    color: value == 'Not added'
                        ? Colors.grey
                        : const Color(0xFF263B39),
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF7FBFA),
      appBar: AppBar(
        title: const Text(
          'Emergency Information',
          style: TextStyle(
            color: _dark,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        backgroundColor: const Color(0xFFF7FBFA),
        foregroundColor: _dark,
        elevation: 0,
      ),
      body: user == null
          ? const Center(child: Text('Please log in to view your information.'))
          : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: _teal),
                  );
                }

                if (snapshot.hasError) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Unable to load your emergency information. Please try again.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                final root = snapshot.data?.data() ?? <String, dynamic>{};
                final nested = root['profile'];
                final profile = nested is Map
                    ? Map<String, dynamic>.from(nested)
                    : root;

                return ListView(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF8F5),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.health_and_safety_outlined,
                              color: _teal, size: 28),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Emergency details preview',
                                  style: TextStyle(
                                    color: _dark,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                SizedBox(height: 6),
                                Text(
                                  'Review the information saved in your profile.',
                                  style: TextStyle(
                                    color: Color(0xFF58716D),
                                    height: 1.4,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      'PERSONAL INFORMATION',
                      style: TextStyle(
                        color: _teal,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _infoTile(
                      icon: Icons.person_outline,
                      title: 'Full Name',
                      value: _value(profile, 'name'),
                    ),
                    _infoTile(
                      icon: Icons.bloodtype_outlined,
                      title: 'Blood Group',
                      value: _value(profile, 'bloodGroup'),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'MEDICAL INFORMATION',
                      style: TextStyle(
                        color: _teal,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _infoTile(
                      icon: Icons.warning_amber_rounded,
                      title: 'Allergies',
                      value: _value(profile, 'allergies'),
                    ),
                    _infoTile(
                      icon: Icons.medical_information_outlined,
                      title: 'Medical Conditions / Notes',
                      value: _value(profile, 'conditions'),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'EMERGENCY CONTACT',
                      style: TextStyle(
                        color: _teal,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _infoTile(
                      icon: Icons.contact_phone_outlined,
                      title: 'Emergency Contact',
                      value: _value(profile, 'emergencyContact'),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF6E8),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFF2E2C4)),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.lock_outline,
                              color: Color(0xFF9A6B20), size: 20),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Privacy notice: This is a private preview only. '
                              'Your QR code does not contain these details. '
                              'Only the fields you select below are shared when you tap Share.',
                              style: TextStyle(
                                color: Color(0xFF76551F),
                                fontSize: 12,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    EmergencyInformationSharePanel(profile: profile),
                  ],
                );
              },
            ),
    );
  }
}
class EmergencyInformationSharePanel extends StatefulWidget {
  final Map<String, dynamic> profile;
  const EmergencyInformationSharePanel({super.key, required this.profile});

  @override
  State<EmergencyInformationSharePanel> createState() =>
      _EmergencyInformationSharePanelState();
}

class _EmergencyInformationSharePanelState
    extends State<EmergencyInformationSharePanel> {
  final Set<String> selected = {};

  static const fields = {
    'name': 'Full Name',
    'bloodGroup': 'Blood Group',
    'allergies': 'Allergies',
    'conditions': 'Medical Conditions / Notes',
    'emergencyContact': 'Emergency Contact',
  };

  String value(String key) {
    final v = widget.profile[key];
    return v == null || v.toString().trim().isEmpty
        ? 'Not added'
        : v.toString().trim();
  }

  Future<void> shareInfo() async {
    if (selected.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm Emergency Information'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('You are about to share these selected details:'),
              const SizedBox(height: 12),
              ...fields.entries
                  .where((entry) => selected.contains(entry.key))
                  .map((entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.value,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(value(entry.key)),
                          ],
                        ),
                      )),
              const SizedBox(height: 8),
              const Text(
                'Recipients may save or forward this information. '
                'Sent copies cannot be remotely recalled.',
                style: TextStyle(fontSize: 12, color: Color(0xFF8A672F)),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF10988B),
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirm & Share'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final buffer = StringBuffer('MEDVAULT AI - EMERGENCY INFORMATION\n\n');

    for (final key in fields.keys) {
      if (selected.contains(key)) {
        buffer.writeln('${fields[key]}: ${value(key)}');
      }
    }

    buffer.writeln('\nUser-shared information. Please verify when needed.');

    await SharePlus.instance.share(
      ShareParams(
        text: buffer.toString(),
        title: 'Emergency Information',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5EFED)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Share Emergency Information',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF173E3B),
            ),
          ),
          const SizedBox(height: 8),
          const Text('Select only the details you want to share.'),
          const SizedBox(height: 12),
          ...fields.entries.map((entry) => CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                activeColor: const Color(0xFF10988B),
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(entry.value),
                subtitle: Text(value(entry.key)),
                value: selected.contains(entry.key),
                onChanged: (checked) {
                  setState(() {
                    if (checked == true) {
                      selected.add(entry.key);
                    } else {
                      selected.remove(entry.key);
                    }
                  });
                },
              )),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: selected.isEmpty ? null : shareInfo,
              icon: const Icon(Icons.share),
              label: const Text('Share Selected Information'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10988B),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Recipients may save or forward shared information. '
            'Sent copies cannot be remotely recalled.',
            style: TextStyle(fontSize: 11, color: Color(0xFF8A672F)),
          ),
        ],
      ),
    );
  }
}
