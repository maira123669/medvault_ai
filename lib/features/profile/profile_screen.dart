import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/preferences_service.dart';
import '../../core/services/offline_pin_service.dart';
import '../offline/pin_access_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService();

  bool _isSaving = false;
  bool _isLoggingOut = false;

  User? get _user => FirebaseAuth.instance.currentUser;

  DocumentReference<Map<String, dynamic>>? get _profileRef {
    final uid = _user?.uid;
    if (uid == null) return null;

    return FirebaseFirestore.instance.collection('users').doc(uid);
  }

  void _message(String message, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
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
    if (_isSaving || _isLoggingOut) return;

    final controller = TextEditingController(text: currentValue);
    final prefs = PreferencesService.instance;
    final lang = prefs.language;

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Text(
          'Edit $label',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: [
            'allergies',
            'conditions',
            'medications',
            'emergencyContact',
          ].contains(key) ? 3 : 1,
          textCapitalization: TextCapitalization.sentences,
          style: TextStyle(
            fontSize: 15,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          decoration: InputDecoration(
            hintText: 'Enter $label',
            filled: true,
            fillColor: Theme.of(context).scaffoldBackgroundColor,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: AppColors.teal,
                width: 1.5,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              AppStrings.get(lang, 'cancel'),
              style: const TextStyle(color: AppColors.muted),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.teal,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () {
              Navigator.pop(dialogContext, controller.text.trim());
            },
            child: Text(AppStrings.get(lang, 'save')),
          ),
        ],
      ),
    );

    controller.dispose();

    if (!mounted || result == null) return;

    if (key == 'name' && result.isEmpty) {
      _message('Name cannot be empty.', error: true);
      return;
    }

    if (result == currentValue) return;

    await _saveField(key, result);
  }

  Future<void> _saveField(String key, String value) async {
    final ref = _profileRef;
    final user = _user;

    if (ref == null || user == null || _isSaving) return;

    setState(() => _isSaving = true);

    try {
      final snapshot = await ref.get();
      final root = snapshot.data() ?? {};
      final existing = root['profile'];

      final profile = existing is Map
          ? Map<String, dynamic>.from(existing)
          : <String, dynamic>{};

      profile[key] = value;

      await ref.set(
        {
          key: value,
          'profile': profile,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      if (key == 'name') {
        try {
          await user.updateDisplayName(value);
        } catch (_) {}
      }

      _message('Profile updated successfully.');
    } catch (e) {
      _message(
        'Unable to save changes. Please try again.',
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _pickProfilePhoto(ImageSource source) async {
    final user = _user;
    final ref = _profileRef;

    if (user == null || ref == null || _isSaving) return;

    try {
      final picker = ImagePicker();

      final image = await picker.pickImage(
        source: source,
        maxWidth: 256,
        maxHeight: 256,
        imageQuality: 45,
      );

      if (image == null || !mounted) return;

      final bytes = await image.readAsBytes();

      if (bytes.length > 180 * 1024) {
        _message('Image is too large. Please choose another photo.', error: true);
        return;
      }

      setState(() => _isSaving = true);

      final encoded = base64Encode(bytes);

      await ref.set({
        'photoBase64': encoded,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      if (mounted) {
        _message('Profile photo updated successfully.');
      }
    } catch (e) {
      if (mounted) {
        _message('Unable to update profile photo. Please try again.', error: true);
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }
  Future<void> _logout() async {
    if (_isLoggingOut || _isSaving) return;
    final prefs = PreferencesService.instance;
    final lang = prefs.language;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Text(
          AppStrings.get(lang, 'logout'),
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: const Text(
          'Are you sure you want to log out of your MedVault AI account?',
          style: TextStyle(
            color: AppColors.muted,
            fontSize: 14,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(AppStrings.get(lang, 'cancel'), style: const TextStyle(color: AppColors.muted)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(AppStrings.get(lang, 'logout')),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isLoggingOut = true);

    try {
      await _authService.logout();
    } catch (e) {
      _message('Unable to log out. Please try again.', error: true);

      if (mounted) {
        setState(() => _isLoggingOut = false);
      }
    }
  }

  int _completion(Map<String, dynamic> profile, String fallbackName) {
    final values = [
      profile['name'] ?? fallbackName,
      profile['phone'],
      profile['city'],
      profile['bloodGroup'],
      profile['allergies'],
      profile['conditions'],
      profile['medications'],
      profile['emergencyContact'],
    ];

    final completed = values.where((value) {
      return value != null && value.toString().trim().isNotEmpty;
    }).length;

    return ((completed / values.length) * 100).round();
  }

  String _value(Map<String, dynamic> profile, String key) {
    return (profile[key] ?? '').toString();
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    final profileRef = _profileRef;
    final prefs = PreferencesService.instance;
    final lang = prefs.language;

    if (user == null || profileRef == null) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Center(
          child: Text(
            'Please sign in to view your profile.',
            style: TextStyle(
              fontSize: 16,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
      );
    }

    return Directionality(
      textDirection: prefs.textDirection,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: profileRef.snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _buildErrorState(lang);
              }

              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.teal,
                  ),
                );
              }

              final root = snapshot.data?.data() ?? {};
              final nested = root['profile'];

              final profile = nested is Map
                  ? Map<String, dynamic>.from(nested)
                  : root;

              final name = _value(profile, 'name').isNotEmpty
                  ? _value(profile, 'name')
                  : (root['name'] ?? user.displayName ?? 'MedVault User');

              final email = user.email ?? 'Email unavailable';
              final progress = _completion(profile, user.displayName ?? '');

              return Column(
                children: [
                  _buildHeader(lang),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
                      physics: const BouncingScrollPhysics(),
                      children: [
                        _buildIdentity(name, email, (root['photoBase64'] ?? profile['photoBase64'] ?? '').toString()),
                        const SizedBox(height: 20),

                        _buildCompletion(progress, lang),
                        const SizedBox(height: 26),

                        _sectionHeading(AppStrings.get(lang, 'personal_info')),
                        const SizedBox(height: 12),
                        _buildPersonalCard(profile, root, lang),
                        const SizedBox(height: 26),

                        _sectionHeading(AppStrings.get(lang, 'medical_passport')),
                        const SizedBox(height: 12),
                        _buildMedicalCard(profile, root, lang),
                        const SizedBox(height: 26),

                        _sectionHeading(AppStrings.get(lang, 'emergency_contacts')),
                        const SizedBox(height: 12),
                        _buildEmergencyCard(profile, root, lang),
                        const SizedBox(height: 26),

                        _sectionHeading(AppStrings.get(lang, 'account_security')),
                        const SizedBox(height: 12),
                        _buildAccountCard(email, lang),
                        const SizedBox(height: 30),

                        _buildOfflinePinButton(),
                        const SizedBox(height: 12),
                        _buildLogoutButton(lang),
                        const SizedBox(height: 22),

                        const Center(
                          child: Text(
                            'MedVault AI â€¢ Encrypted Personal Health Vault System',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.2,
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
      ),
    );
  }

  Widget _buildErrorState(String lang) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 52,
              color: AppColors.muted,
            ),
            const SizedBox(height: 16),
            const Text(
              'Unable to load your profile.',
              style: TextStyle(
                color: AppColors.dark,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Please check your internet connection and try again.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => setState(() {}),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.teal,
              ),
              child: Text(AppStrings.get(lang, 'retry')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(String lang) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: const Border(
          bottom: BorderSide(color: AppColors.border),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              AppStrings.get(lang, 'health_passport'),
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 24,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
              ),
            ),
          ),
          if (_isSaving)
            const SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.teal,
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _showPhotoOptions() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Wrap(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Text(
                'Update Profile Photo',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded, color: AppColors.teal),
              title: const Text('Take a Photo'),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickProfilePhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded, color: AppColors.teal),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickProfilePhoto(ImageSource.gallery);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildIdentity(String name, String email, String photoBase64) {
    final initial = name.trim().isNotEmpty
        ? name.trim()[0].toUpperCase()
        : 'M';

    Widget avatarContent;

    try {
      avatarContent = photoBase64.isNotEmpty
          ? Image.memory(
              base64Decode(photoBase64),
              width: 68,
              height: 68,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Center(
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            )
          : Center(
              child: Text(
                initial,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                ),
              ),
            );
    } catch (_) {
      avatarContent = Center(
        child: Text(
          initial,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 30,
            fontWeight: FontWeight.w900,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.darkTeal, AppColors.teal],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.teal.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.22),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.7),
                    width: 2.2,
                  ),
                ),
                child: ClipOval(child: avatarContent),
              ),
              Positioned(
                right: -4,
                bottom: -4,
                child: Material(
                  color: Colors.white,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _showPhotoOptions,
                    child: const Padding(
                      padding: EdgeInsets.all(6),
                      child: Icon(
                        Icons.camera_alt_rounded,
                        color: AppColors.teal,
                        size: 16,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 16),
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
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  email,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.verified_user_rounded,
                        color: Colors.white,
                        size: 14,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Health Account',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildCompletion(int progress, String lang) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  AppStrings.get(lang, 'completion_gauge'),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.pale,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$progress%',
                  style: const TextStyle(
                    color: AppColors.teal,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress / 100,
              minHeight: 9,
              backgroundColor: AppColors.pale,
              color: AppColors.teal,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Keep your medical information up to date for emergency situations.',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeading(String title) {
    return Text(
      title,
      style: TextStyle(
        color: Theme.of(context).colorScheme.onSurface,
        fontSize: 17,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.3,
      ),
    );
  }

  Widget _buildPersonalCard(Map<String, dynamic> profile, Map<String, dynamic> root, String lang) {
    final name = _value(profile, 'name').isNotEmpty
        ? _value(profile, 'name')
        : (_value(root, 'name').isNotEmpty ? _value(root, 'name') : (_user?.displayName ?? ''));

    final phone = _value(profile, 'phone').isNotEmpty ? _value(profile, 'phone') : _value(root, 'phone');
    final city = _value(profile, 'city').isNotEmpty ? _value(profile, 'city') : _value(root, 'city');

    return _buildInfoCard([
      _infoRow(
        Icons.person_outline_rounded,
        AppStrings.get(lang, 'full_name'),
        name,
            () => _editField('name', AppStrings.get(lang, 'full_name'), name),
      ),
      _infoRow(
        Icons.phone_outlined,
        AppStrings.get(lang, 'phone_number'),
        phone,
            () => _editField('phone', AppStrings.get(lang, 'phone_number'), phone),
      ),
      _infoRow(
        Icons.location_city_outlined,
        AppStrings.get(lang, 'current_city'),
        city,
            () => _editField('city', AppStrings.get(lang, 'current_city'), city),
        isLast: true,
      ),
    ]);
  }

  Widget _buildMedicalCard(Map<String, dynamic> profile, Map<String, dynamic> root, String lang) {
    final bloodGroup = _value(profile, 'bloodGroup').isNotEmpty ? _value(profile, 'bloodGroup') : _value(root, 'bloodGroup');
    final allergies = _value(profile, 'allergies').isNotEmpty ? _value(profile, 'allergies') : _value(root, 'allergies');
    final conditions = _value(profile, 'conditions').isNotEmpty ? _value(profile, 'conditions') : _value(root, 'conditions');
    final medications = _value(profile, 'medications').isNotEmpty ? _value(profile, 'medications') : _value(root, 'medications');

    return _buildInfoCard([
      _infoRow(
        Icons.bloodtype_outlined,
        AppStrings.get(lang, 'blood_group'),
        bloodGroup,
            () => _editField('bloodGroup', AppStrings.get(lang, 'blood_group'), bloodGroup),
        iconColor: const Color(0xFFD9534F),
      ),
      _infoRow(
        Icons.warning_amber_rounded,
        AppStrings.get(lang, 'known_allergies'),
        allergies,
            () => _editField('allergies', AppStrings.get(lang, 'known_allergies'), allergies),
        iconColor: const Color(0xFFB97932),
      ),
      _infoRow(
        Icons.medical_information_outlined,
        AppStrings.get(lang, 'chronic_conditions'),
        conditions,
            () => _editField('conditions', AppStrings.get(lang, 'chronic_conditions'), conditions),
      ),
      _infoRow(
        Icons.medication_outlined,
        AppStrings.get(lang, 'current_medications'),
        medications,
            () => _editField('medications', AppStrings.get(lang, 'current_medications'), medications),
        isLast: true,
      ),
    ]);
  }

  Widget _buildEmergencyCard(Map<String, dynamic> profile, Map<String, dynamic> root, String lang) {
    final emergencyContact = _value(profile, 'emergencyContact').isNotEmpty ? _value(profile, 'emergencyContact') : _value(root, 'emergencyContact');

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.emergencyBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.emergencyBorder),
      ),
      child: _infoRow(
        Icons.contact_emergency_outlined,
        AppStrings.get(lang, 'emergency_contact'),
        emergencyContact,
            () => _editField(
          'emergencyContact',
          AppStrings.get(lang, 'emergency_contact'),
          emergencyContact,
        ),
        iconColor: AppColors.red,
        isLast: true,
      ),
    );
  }

  Widget _buildInfoCard(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.dark.withValues(alpha: 0.025),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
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
        bool isLast = false,
      }) {
    final hasValue = value.trim().isNotEmpty;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 44,
                width: 44,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  icon,
                  color: iconColor,
                  size: 23,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      hasValue ? value : 'Tap edit to add',
                      style: TextStyle(
                        color: hasValue ? Theme.of(context).colorScheme.onSurface : AppColors.muted,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Edit $label',
                onPressed: (_isSaving || _isLoggingOut) ? null : onEdit,
                icon: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: AppColors.pale,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.edit_outlined,
                    color: AppColors.teal,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (!isLast)
          const Divider(
            height: 1,
            color: AppColors.border,
          ),
      ],
    );
  }

  Widget _buildAccountCard(String email, String lang) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.dark.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 44,
            width: 44,
            decoration: BoxDecoration(
              color: AppColors.pale,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.email_outlined,
              color: AppColors.teal,
              size: 23,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.get(lang, 'account_email'),
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  email,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }


  Future<void> _manageOfflinePin() async {
    if (_isLoggingOut || _isSaving) return;

    var completed = false;

    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (pinContext) => PinSetupScreen(
          onComplete: () {
            completed = true;
            Navigator.pop(pinContext);
          },
        ),
      ),
    );

    if (mounted && completed) {
      _message('Offline PIN saved successfully.');
    }
  }

  Widget _buildOfflinePinButton() {
    return SizedBox(
      height: 54,
      child: OutlinedButton.icon(
        onPressed: (_isLoggingOut || _isSaving)
            ? null
            : _manageOfflinePin,
        icon: const Icon(
          Icons.phonelink_lock_rounded,
          size: 20,
        ),
        label: const Text('Set / Change Offline PIN'),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.teal,
          side: const BorderSide(
            color: AppColors.teal,
            width: 1.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
  Widget _buildLogoutButton(String lang) {
    return SizedBox(
      height: 54,
      child: OutlinedButton.icon(
        onPressed: (_isLoggingOut || _isSaving) ? null : _logout,
        icon: _isLoggingOut
            ? const SizedBox(
          height: 20,
          width: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.red,
          ),
        )
            : const Icon(
          Icons.logout_rounded,
          size: 20,
        ),
        label: Text(
          _isLoggingOut ? 'Logging out...' : AppStrings.get(lang, 'logout'),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.red,
          side: const BorderSide(
            color: AppColors.emergencyBorder,
            width: 1.3,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 15,
          ),
        ),
      ),
    );
  }
}


