
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/auth_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService();

  final List<Map<String, String>> _fields = [
    {'key': 'name', 'label': 'Full name', 'hint': 'Enter your full name'},
    {'key': 'phone', 'label': 'Phone number', 'hint': 'Enter phone number'},
    {'key': 'city', 'label': 'City', 'hint': 'Enter your city'},
    {'key': 'bloodGroup', 'label': 'Blood group', 'hint': 'Example: O+'},
    {'key': 'allergies', 'label': 'Allergies', 'hint': 'Enter known allergies'},
    {
      'key': 'conditions',
      'label': 'Medical conditions',
      'hint': 'Enter relevant conditions'
    },
    {
      'key': 'emergencyContact',
      'label': 'Emergency contact',
      'hint': 'Enter emergency contact number'
    },
  ];

  bool _isSaving = false;
  bool _isLoggingOut = false;

  User? get _user => FirebaseAuth.instance.currentUser;

  DocumentReference<Map<String, dynamic>>? get _profileRef {
    final uid = _user?.uid;
    if (uid == null) return null;

    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid);
  }

  void _message(String value, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(value),
        backgroundColor: error ? AppColors.red : AppColors.dark,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _editField(
      String key,
      String label,
      String currentValue,
      ) async {
    final controller = TextEditingController(text: currentValue);

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Edit $label'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: key == 'allergies' || key == 'conditions' ? 3 : 1,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: 'Enter $label',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.teal,
            ),
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (result == null) return;

    if (key == 'name' && result.isEmpty) {
      _message('Name cannot be empty.', error: true);
      return;
    }

    await _saveField(key, result);
  }

  Future<void> _saveField(String key, String value) async {
    final ref = _profileRef;
    if (ref == null || _isSaving) return;

    setState(() => _isSaving = true);

    try {
      await ref.set({
        'profile': {
          key: value,
        },
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (key == 'name') {
        await _user?.updateDisplayName(value);
        await _user?.reload();
      }

      _message('Profile updated successfully.');
    } catch (e) {
      _message(
        'Unable to save changes. Please check your connection.',
        error: true,
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _logout() async {
    if (_isLoggingOut) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          'Are you sure you want to log out of MedVault AI?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Stay logged in'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.red,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isLoggingOut = true);

    try {
      await _authService.logout();
      // AuthGate observes FirebaseAuth state and opens LoginScreen.
    } catch (e) {
      _message('Unable to log out. Please try again.', error: true);
      if (mounted) setState(() => _isLoggingOut = false);
    }
  }

  int _completion(Map<String, dynamic> profile) {
    final keys = [
      'name',
      'phone',
      'city',
      'bloodGroup',
      'allergies',
      'conditions',
      'emergencyContact',
    ];

    final completed = keys.where((key) {
      return (profile[key] ?? '').toString().trim().isNotEmpty;
    }).length;

    return ((completed / keys.length) * 100).round();
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Please sign in to view your profile.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _profileRef!.snapshots(),
          builder: (context, snapshot) {
            final root = snapshot.data?.data() ?? {};
            final nested = root['profile'];
            final profile = nested is Map
                ? Map<String, dynamic>.from(nested)
                : root;

            final name = (profile['name'] ??
                user.displayName ??
                'MedVault User')
                .toString();

            final email = user.email ?? 'Email unavailable';
            final progress = _completion(profile);

            return Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 5, 20, 30),
                    children: [
                      _buildIdentity(name, email),
                      const SizedBox(height: 17),
                      _buildCompletion(progress),
                      const SizedBox(height: 22),
                      _sectionHeading('Personal information'),
                      const SizedBox(height: 10),
                      _buildPersonalCard(profile),
                      const SizedBox(height: 22),
                      _sectionHeading('Medical information'),
                      const SizedBox(height: 10),
                      _buildMedicalCard(profile),
                      const SizedBox(height: 22),
                      _sectionHeading('Emergency information'),
                      const SizedBox(height: 10),
                      _buildEmergencyCard(profile),
                      const SizedBox(height: 22),
                      _buildAccountCard(email),
                      const SizedBox(height: 22),
                      _buildLogoutButton(),
                      const SizedBox(height: 15),
                      const Center(
                        child: Text(
                          'MedVault AI • Your Personal Health Vault',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 10,
                          ),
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

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 17, 20, 14),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'My Profile',
              style: TextStyle(
                color: AppColors.dark,
                fontSize: 23,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (_isSaving)
            const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.teal,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildIdentity(String name, String email) {
    final initial = name.trim().isNotEmpty
        ? name.trim()[0].toUpperCase()
        : 'M';

    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.teal, AppColors.darkTeal],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: Colors.white.withValues(alpha: 0.2),
            child: Text(
              initial,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 25,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 9),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'MedVault account',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.verified_user_outlined,
            color: Colors.white70,
            size: 25,
          ),
        ],
      ),
    );
  }

  Widget _buildCompletion(int progress) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Profile completion',
                  style: TextStyle(
                    color: AppColors.dark,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '$progress%',
                style: const TextStyle(
                  color: AppColors.teal,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress / 100,
              minHeight: 8,
              backgroundColor: AppColors.pale,
              color: AppColors.teal,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Complete your details to keep your health information organized.',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeading(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: AppColors.dark,
        fontSize: 15,
        fontWeight: FontWeight.w800,
      ),
    );
  }

  Widget _buildPersonalCard(Map<String, dynamic> profile) {
    return _buildInfoCard([
      _infoRow(
        Icons.person_outline_rounded,
        'Full name',
        (profile['name'] ?? _user?.displayName ?? '').toString(),
            () => _editField(
          'name',
          'Full name',
          (profile['name'] ?? _user?.displayName ?? '').toString(),
        ),
      ),
      _infoRow(
        Icons.phone_outlined,
        'Phone number',
        (profile['phone'] ?? '').toString(),
            () => _editField(
          'phone',
          'Phone number',
          (profile['phone'] ?? '').toString(),
        ),
      ),
      _infoRow(
        Icons.location_city_outlined,
        'City',
        (profile['city'] ?? '').toString(),
            () => _editField(
          'city',
          'City',
          (profile['city'] ?? '').toString(),
        ),
      ),
    ]);
  }

  Widget _buildMedicalCard(Map<String, dynamic> profile) {
    return _buildInfoCard([
      _infoRow(
        Icons.bloodtype_outlined,
        'Blood group',
        (profile['bloodGroup'] ?? '').toString(),
            () => _editField(
          'bloodGroup',
          'Blood group',
          (profile['bloodGroup'] ?? '').toString(),
        ),
      ),
      _infoRow(
        Icons.warning_amber_rounded,
        'Allergies',
        (profile['allergies'] ?? '').toString(),
            () => _editField(
          'allergies',
          'Allergies',
          (profile['allergies'] ?? '').toString(),
        ),
      ),
      _infoRow(
        Icons.medical_information_outlined,
        'Medical conditions',
        (profile['conditions'] ?? '').toString(),
            () => _editField(
          'conditions',
          'Medical conditions',
          (profile['conditions'] ?? '').toString(),
        ),
      ),
    ]);
  }

  Widget _buildEmergencyCard(Map<String, dynamic> profile) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.emergencyBg,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.emergencyBorder),
      ),
      child: _infoRow(
        Icons.contact_emergency_outlined,
        'Emergency contact',
        (profile['emergencyContact'] ?? '').toString(),
            () => _editField(
          'emergencyContact',
          'Emergency contact',
          (profile['emergencyContact'] ?? '').toString(),
        ),
        iconColor: AppColors.red,
      ),
    );
  }

  Widget _buildInfoCard(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(children: children),
    );
  }

  Widget _infoRow(
      IconData icon,
      String label,
      String value,
      VoidCallback onEdit, {
        Color iconColor = AppColors.teal,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          Container(
            height: 36,
            width: 36,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: iconColor, size: 19),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value.isEmpty ? 'Not added yet' : value,
                  style: TextStyle(
                    color: value.isEmpty
                        ? AppColors.muted
                        : AppColors.dark,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit $label',
            onPressed: _isSaving ? null : onEdit,
            icon: const Icon(
              Icons.edit_outlined,
              color: AppColors.teal,
              size: 18,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountCard(String email) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.email_outlined,
            color: AppColors.teal,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Account email',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  email,
                  style: const TextStyle(
                    color: AppColors.dark,
                    fontSize: 12,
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

  Widget _buildLogoutButton() {
    return SizedBox(
      height: 51,
      child: OutlinedButton.icon(
        onPressed: _isLoggingOut ? null : _logout,
        icon: _isLoggingOut
            ? const SizedBox(
          height: 17,
          width: 17,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.red,
          ),
        )
            : const Icon(Icons.logout_rounded),
        label: Text(_isLoggingOut ? 'Logging out...' : 'Log out'),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.red,
          side: const BorderSide(color: AppColors.emergencyBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/auth_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService();

  final List<Map<String, String>> _fields = [
    {'key': 'name', 'label': 'Full name', 'hint': 'Enter your full name'},
    {'key': 'phone', 'label': 'Phone number', 'hint': 'Enter phone number'},
    {'key': 'city', 'label': 'City', 'hint': 'Enter your city'},
    {'key': 'bloodGroup', 'label': 'Blood group', 'hint': 'Example: O+'},
    {'key': 'allergies', 'label': 'Allergies', 'hint': 'Enter known allergies'},
    {
      'key': 'conditions',
      'label': 'Medical conditions',
      'hint': 'Enter relevant conditions'
    },
    {
      'key': 'emergencyContact',
      'label': 'Emergency contact',
      'hint': 'Enter emergency contact number'
    },
  ];

  bool _isSaving = false;
  bool _isLoggingOut = false;

  User? get _user => FirebaseAuth.instance.currentUser;

  DocumentReference<Map<String, dynamic>>? get _profileRef {
    final uid = _user?.uid;
    if (uid == null) return null;

    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid);
  }

  void _message(String value, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(value),
        backgroundColor: error ? AppColors.red : AppColors.dark,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _editField(
      String key,
      String label,
      String currentValue,
      ) async {
    final controller = TextEditingController(text: currentValue);

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Edit $label'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: key == 'allergies' || key == 'conditions' ? 3 : 1,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: 'Enter $label',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.teal,
            ),
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (result == null) return;

    if (key == 'name' && result.isEmpty) {
      _message('Name cannot be empty.', error: true);
      return;
    }

    await _saveField(key, result);
  }

  Future<void> _saveField(String key, String value) async {
    final ref = _profileRef;
    if (ref == null || _isSaving) return;

    setState(() => _isSaving = true);

    try {
      await ref.set({
        'profile': {
          key: value,
        },
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (key == 'name') {
        await _user?.updateDisplayName(value);
        await _user?.reload();
      }

      _message('Profile updated successfully.');
    } catch (e) {
      _message(
        'Unable to save changes. Please check your connection.',
        error: true,
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _logout() async {
    if (_isLoggingOut) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          'Are you sure you want to log out of MedVault AI?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Stay logged in'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.red,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isLoggingOut = true);

    try {
      await _authService.logout();
      // AuthGate observes FirebaseAuth state and opens LoginScreen.
    } catch (e) {
      _message('Unable to log out. Please try again.', error: true);
      if (mounted) setState(() => _isLoggingOut = false);
    }
  }

  int _completion(Map<String, dynamic> profile) {
    final keys = [
      'name',
      'phone',
      'city',
      'bloodGroup',
      'allergies',
      'conditions',
      'emergencyContact',
    ];

    final completed = keys.where((key) {
      return (profile[key] ?? '').toString().trim().isNotEmpty;
    }).length;

    return ((completed / keys.length) * 100).round();
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Please sign in to view your profile.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _profileRef!.snapshots(),
          builder: (context, snapshot) {
            final root = snapshot.data?.data() ?? {};
            final nested = root['profile'];
            final profile = nested is Map
                ? Map<String, dynamic>.from(nested)
                : root;

            final name = (profile['name'] ??
                user.displayName ??
                'MedVault User')
                .toString();

            final email = user.email ?? 'Email unavailable';
            final progress = _completion(profile);

            return Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 5, 20, 30),
                    children: [
                      _buildIdentity(name, email),
                      const SizedBox(height: 17),
                      _buildCompletion(progress),
                      const SizedBox(height: 22),
                      _sectionHeading('Personal information'),
                      const SizedBox(height: 10),
                      _buildPersonalCard(profile),
                      const SizedBox(height: 22),
                      _sectionHeading('Medical information'),
                      const SizedBox(height: 10),
                      _buildMedicalCard(profile),
                      const SizedBox(height: 22),
                      _sectionHeading('Emergency information'),
                      const SizedBox(height: 10),
                      _buildEmergencyCard(profile),
                      const SizedBox(height: 22),
                      _buildAccountCard(email),
                      const SizedBox(height: 22),
                      _buildLogoutButton(),
                      const SizedBox(height: 15),
                      const Center(
                        child: Text(
                          'MedVault AI • Your Personal Health Vault',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 10,
                          ),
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

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 17, 20, 14),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'My Profile',
              style: TextStyle(
                color: AppColors.dark,
                fontSize: 23,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (_isSaving)
            const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.teal,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildIdentity(String name, String email) {
    final initial = name.trim().isNotEmpty
        ? name.trim()[0].toUpperCase()
        : 'M';

    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.teal, AppColors.darkTeal],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: Colors.white.withValues(alpha: 0.2),
            child: Text(
              initial,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 25,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 9),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'MedVault account',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.verified_user_outlined,
            color: Colors.white70,
            size: 25,
          ),
        ],
      ),
    );
  }

  Widget _buildCompletion(int progress) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Profile completion',
                  style: TextStyle(
                    color: AppColors.dark,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '$progress%',
                style: const TextStyle(
                  color: AppColors.teal,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress / 100,
              minHeight: 8,
              backgroundColor: AppColors.pale,
              color: AppColors.teal,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Complete your details to keep your health information organized.',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeading(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: AppColors.dark,
        fontSize: 15,
        fontWeight: FontWeight.w800,
      ),
    );
  }

  Widget _buildPersonalCard(Map<String, dynamic> profile) {
    return _buildInfoCard([
      _infoRow(
        Icons.person_outline_rounded,
        'Full name',
        (profile['name'] ?? _user?.displayName ?? '').toString(),
            () => _editField(
          'name',
          'Full name',
          (profile['name'] ?? _user?.displayName ?? '').toString(),
        ),
      ),
      _infoRow(
        Icons.phone_outlined,
        'Phone number',
        (profile['phone'] ?? '').toString(),
            () => _editField(
          'phone',
          'Phone number',
          (profile['phone'] ?? '').toString(),
        ),
      ),
      _infoRow(
        Icons.location_city_outlined,
        'City',
        (profile['city'] ?? '').toString(),
            () => _editField(
          'city',
          'City',
          (profile['city'] ?? '').toString(),
        ),
      ),
    ]);
  }

  Widget _buildMedicalCard(Map<String, dynamic> profile) {
    return _buildInfoCard([
      _infoRow(
        Icons.bloodtype_outlined,
        'Blood group',
        (profile['bloodGroup'] ?? '').toString(),
            () => _editField(
          'bloodGroup',
          'Blood group',
          (profile['bloodGroup'] ?? '').toString(),
        ),
      ),
      _infoRow(
        Icons.warning_amber_rounded,
        'Allergies',
        (profile['allergies'] ?? '').toString(),
            () => _editField(
          'allergies',
          'Allergies',
          (profile['allergies'] ?? '').toString(),
        ),
      ),
      _infoRow(
        Icons.medical_information_outlined,
        'Medical conditions',
        (profile['conditions'] ?? '').toString(),
            () => _editField(
          'conditions',
          'Medical conditions',
          (profile['conditions'] ?? '').toString(),
        ),
      ),
    ]);
  }

  Widget _buildEmergencyCard(Map<String, dynamic> profile) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.emergencyBg,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.emergencyBorder),
      ),
      child: _infoRow(
        Icons.contact_emergency_outlined,
        'Emergency contact',
        (profile['emergencyContact'] ?? '').toString(),
            () => _editField(
          'emergencyContact',
          'Emergency contact',
          (profile['emergencyContact'] ?? '').toString(),
        ),
        iconColor: AppColors.red,
      ),
    );
  }

  Widget _buildInfoCard(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(children: children),
    );
  }

  Widget _infoRow(
      IconData icon,
      String label,
      String value,
      VoidCallback onEdit, {
        Color iconColor = AppColors.teal,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          Container(
            height: 36,
            width: 36,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: iconColor, size: 19),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value.isEmpty ? 'Not added yet' : value,
                  style: TextStyle(
                    color: value.isEmpty
                        ? AppColors.muted
                        : AppColors.dark,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit $label',
            onPressed: _isSaving ? null : onEdit,
            icon: const Icon(
              Icons.edit_outlined,
              color: AppColors.teal,
              size: 18,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountCard(String email) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.email_outlined,
            color: AppColors.teal,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Account email',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  email,
                  style: const TextStyle(
                    color: AppColors.dark,
                    fontSize: 12,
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

  Widget _buildLogoutButton() {
    return SizedBox(
      height: 51,
      child: OutlinedButton.icon(
        onPressed: _isLoggingOut ? null : _logout,
        icon: _isLoggingOut
            ? const SizedBox(
          height: 17,
          width: 17,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.red,
          ),
        )
            : const Icon(Icons.logout_rounded),
        label: Text(_isLoggingOut ? 'Logging out...' : 'Log out'),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.red,
          side: const BorderSide(color: AppColors.emergencyBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/auth_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService();

  final List<Map<String, String>> _fields = [
    {'key': 'name', 'label': 'Full name', 'hint': 'Enter your full name'},
    {'key': 'phone', 'label': 'Phone number', 'hint': 'Enter phone number'},
    {'key': 'city', 'label': 'City', 'hint': 'Enter your city'},
    {'key': 'bloodGroup', 'label': 'Blood group', 'hint': 'Example: O+'},
    {'key': 'allergies', 'label': 'Allergies', 'hint': 'Enter known allergies'},
    {
      'key': 'conditions',
      'label': 'Medical conditions',
      'hint': 'Enter relevant conditions'
    },
    {
      'key': 'emergencyContact',
      'label': 'Emergency contact',
      'hint': 'Enter emergency contact number'
    },
  ];

  bool _isSaving = false;
  bool _isLoggingOut = false;

  User? get _user => FirebaseAuth.instance.currentUser;

  DocumentReference<Map<String, dynamic>>? get _profileRef {
    final uid = _user?.uid;
    if (uid == null) return null;

    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid);
  }

  void _message(String value, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(value),
        backgroundColor: error ? AppColors.red : AppColors.dark,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _editField(
      String key,
      String label,
      String currentValue,
      ) async {
    final controller = TextEditingController(text: currentValue);

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Edit $label'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: key == 'allergies' || key == 'conditions' ? 3 : 1,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: 'Enter $label',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.teal,
            ),
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (result == null) return;

    if (key == 'name' && result.isEmpty) {
      _message('Name cannot be empty.', error: true);
      return;
    }

    await _saveField(key, result);
  }

  Future<void> _saveField(String key, String value) async {
    final ref = _profileRef;
    if (ref == null || _isSaving) return;

    setState(() => _isSaving = true);

    try {
      await ref.set({
        'profile': {
          key: value,
        },
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (key == 'name') {
        await _user?.updateDisplayName(value);
        await _user?.reload();
      }

      _message('Profile updated successfully.');
    } catch (e) {
      _message(
        'Unable to save changes. Please check your connection.',
        error: true,
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _logout() async {
    if (_isLoggingOut) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          'Are you sure you want to log out of MedVault AI?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Stay logged in'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.red,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isLoggingOut = true);

    try {
      await _authService.logout();
      // AuthGate observes FirebaseAuth state and opens LoginScreen.
    } catch (e) {
      _message('Unable to log out. Please try again.', error: true);
      if (mounted) setState(() => _isLoggingOut = false);
    }
  }

  int _completion(Map<String, dynamic> profile) {
    final keys = [
      'name',
      'phone',
      'city',
      'bloodGroup',
      'allergies',
      'conditions',
      'emergencyContact',
    ];

    final completed = keys.where((key) {
      return (profile[key] ?? '').toString().trim().isNotEmpty;
    }).length;

    return ((completed / keys.length) * 100).round();
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Please sign in to view your profile.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _profileRef!.snapshots(),
          builder: (context, snapshot) {
            final root = snapshot.data?.data() ?? {};
            final nested = root['profile'];
            final profile = nested is Map
                ? Map<String, dynamic>.from(nested)
                : root;

            final name = (profile['name'] ??
                user.displayName ??
                'MedVault User')
                .toString();

            final email = user.email ?? 'Email unavailable';
            final progress = _completion(profile);

            return Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 5, 20, 30),
                    children: [
                      _buildIdentity(name, email),
                      const SizedBox(height: 17),
                      _buildCompletion(progress),
                      const SizedBox(height: 22),
                      _sectionHeading('Personal information'),
                      const SizedBox(height: 10),
                      _buildPersonalCard(profile),
                      const SizedBox(height: 22),
                      _sectionHeading('Medical information'),
                      const SizedBox(height: 10),
                      _buildMedicalCard(profile),
                      const SizedBox(height: 22),
                      _sectionHeading('Emergency information'),
                      const SizedBox(height: 10),
                      _buildEmergencyCard(profile),
                      const SizedBox(height: 22),
                      _buildAccountCard(email),
                      const SizedBox(height: 22),
                      _buildLogoutButton(),
                      const SizedBox(height: 15),
                      const Center(
                        child: Text(
                          'MedVault AI • Your Personal Health Vault',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 10,
                          ),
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

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 17, 20, 14),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'My Profile',
              style: TextStyle(
                color: AppColors.dark,
                fontSize: 23,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (_isSaving)
            const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.teal,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildIdentity(String name, String email) {
    final initial = name.trim().isNotEmpty
        ? name.trim()[0].toUpperCase()
        : 'M';

    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.teal, AppColors.darkTeal],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: Colors.white.withValues(alpha: 0.2),
            child: Text(
              initial,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 25,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 9),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'MedVault account',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.verified_user_outlined,
            color: Colors.white70,
            size: 25,
          ),
        ],
      ),
    );
  }

  Widget _buildCompletion(int progress) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Profile completion',
                  style: TextStyle(
                    color: AppColors.dark,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '$progress%',
                style: const TextStyle(
                  color: AppColors.teal,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress / 100,
              minHeight: 8,
              backgroundColor: AppColors.pale,
              color: AppColors.teal,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Complete your details to keep your health information organized.',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeading(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: AppColors.dark,
        fontSize: 15,
        fontWeight: FontWeight.w800,
      ),
    );
  }

  Widget _buildPersonalCard(Map<String, dynamic> profile) {
    return _buildInfoCard([
      _infoRow(
        Icons.person_outline_rounded,
        'Full name',
        (profile['name'] ?? _user?.displayName ?? '').toString(),
            () => _editField(
          'name',
          'Full name',
          (profile['name'] ?? _user?.displayName ?? '').toString(),
        ),
      ),
      _infoRow(
        Icons.phone_outlined,
        'Phone number',
        (profile['phone'] ?? '').toString(),
            () => _editField(
          'phone',
          'Phone number',
          (profile['phone'] ?? '').toString(),
        ),
      ),
      _infoRow(
        Icons.location_city_outlined,
        'City',
        (profile['city'] ?? '').toString(),
            () => _editField(
          'city',
          'City',
          (profile['city'] ?? '').toString(),
        ),
      ),
    ]);
  }

  Widget _buildMedicalCard(Map<String, dynamic> profile) {
    return _buildInfoCard([
      _infoRow(
        Icons.bloodtype_outlined,
        'Blood group',
        (profile['bloodGroup'] ?? '').toString(),
            () => _editField(
          'bloodGroup',
          'Blood group',
          (profile['bloodGroup'] ?? '').toString(),
        ),
      ),
      _infoRow(
        Icons.warning_amber_rounded,
        'Allergies',
        (profile['allergies'] ?? '').toString(),
            () => _editField(
          'allergies',
          'Allergies',
          (profile['allergies'] ?? '').toString(),
        ),
      ),
      _infoRow(
        Icons.medical_information_outlined,
        'Medical conditions',
        (profile['conditions'] ?? '').toString(),
            () => _editField(
          'conditions',
          'Medical conditions',
          (profile['conditions'] ?? '').toString(),
        ),
      ),
    ]);
  }

  Widget _buildEmergencyCard(Map<String, dynamic> profile) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.emergencyBg,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.emergencyBorder),
      ),
      child: _infoRow(
        Icons.contact_emergency_outlined,
        'Emergency contact',
        (profile['emergencyContact'] ?? '').toString(),
            () => _editField(
          'emergencyContact',
          'Emergency contact',
          (profile['emergencyContact'] ?? '').toString(),
        ),
        iconColor: AppColors.red,
      ),
    );
  }

  Widget _buildInfoCard(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(children: children),
    );
  }

  Widget _infoRow(
      IconData icon,
      String label,
      String value,
      VoidCallback onEdit, {
        Color iconColor = AppColors.teal,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          Container(
            height: 36,
            width: 36,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: iconColor, size: 19),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value.isEmpty ? 'Not added yet' : value,
                  style: TextStyle(
                    color: value.isEmpty
                        ? AppColors.muted
                        : AppColors.dark,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit $label',
            onPressed: _isSaving ? null : onEdit,
            icon: const Icon(
              Icons.edit_outlined,
              color: AppColors.teal,
              size: 18,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountCard(String email) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.email_outlined,
            color: AppColors.teal,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Account email',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  email,
                  style: const TextStyle(
                    color: AppColors.dark,
                    fontSize: 12,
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

  Widget _buildLogoutButton() {
    return SizedBox(
      height: 51,
      child: OutlinedButton.icon(
        onPressed: _isLoggingOut ? null : _logout,
        icon: _isLoggingOut
            ? const SizedBox(
          height: 17,
          width: 17,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.red,
          ),
        )
            : const Icon(Icons.logout_rounded),
        label: Text(_isLoggingOut ? 'Logging out...' : 'Log out'),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.red,
          side: const BorderSide(color: AppColors.emergencyBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
