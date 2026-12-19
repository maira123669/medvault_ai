import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/constants/app_colors.dart';
import 'services/injury_monitor_storage.dart';
import 'screens/injury_history_screen.dart';

class InjuryScannerScreen extends StatefulWidget {
  const InjuryScannerScreen({super.key});

  @override
  State<InjuryScannerScreen> createState() => _InjuryScannerScreenState();
}

class _InjuryScannerScreenState extends State<InjuryScannerScreen> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _notesController = TextEditingController();

  File? _image;
  String _concern = 'Skin or visible concern';
  bool _loading = false;

  final List<String> _concerns = [
    'Skin or visible concern',
    'Wound or irritation',
    'Swelling',
    'Hand or finger concern',
    'Burn or redness',
    'Other concern',
  ];

  Future<void> _pickImage(ImageSource source) async {
    try {
      final selected = await _picker.pickImage(
        source: source,
        imageQuality: 85,
      );

      if (!mounted || selected == null) return;

      setState(() => _image = File(selected.path));
    } catch (_) {
      if (!mounted) return;
      _message('Unable to select image. Please try again.');
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _saveSession() async {
    if (_image == null && _notesController.text.trim().isEmpty) {
      _message('Please add an image or observations first.');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _message('Please sign in before saving your history.');
      return;
    }

    setState(() => _loading = true);

    try {
      await InjuryMonitorStorage.instance.saveSession(
        uid: user.uid,
        imagePath: _image?.path,
        concern: _concern,
        notes: _notesController.text,
      );

      if (!mounted) return;

      setState(() {
        _image = null;
        _concern = 'Skin or visible concern';
        _notesController.clear();
        _loading = false;
      });

      _message('Saved successfully to your Injury History.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      _message('Could not save this session. Please try again.');
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Smart Injury Monitor',
          style: TextStyle(
            color: AppColors.dark,
            fontWeight: FontWeight.w800,
          ),
        ),
        backgroundColor: AppColors.pale,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.dark),
        actions: [
          IconButton(
            tooltip: 'Injury History',
            icon: const Icon(Icons.history_rounded),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const InjuryHistoryScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFEFFFFB),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                children: [
                  Icon(Icons.health_and_safety_rounded,
                      color: AppColors.teal, size: 42),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Visual Injury Monitor',
                          style: TextStyle(
                            color: AppColors.dark,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Save dated photos and your own observations to review over time.',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              '1. CAPTURE YOUR IMAGE',
              style: TextStyle(
                color: AppColors.dark,
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  if (_image != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.file(
                        _image!,
                        width: double.infinity,
                        height: 230,
                        fit: BoxFit.cover,
                      ),
                    )
                  else
                    Container(
                      height: 180,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.pale,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_a_photo_outlined,
                              size: 46, color: AppColors.teal),
                          SizedBox(height: 10),
                          Text(
                            'No image selected',
                            style: TextStyle(
                              color: AppColors.muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _loading
                              ? null
                              : () => _pickImage(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt_outlined),
                          label: const Text('Camera'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _loading
                              ? null
                              : () => _pickImage(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_outlined),
                          label: const Text('Gallery'),
                        ),
                      ),
                    ],
                  ),
                  if (_image != null)
                    TextButton.icon(
                      onPressed: _loading
                          ? null
                          : () => setState(() => _image = null),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Remove image'),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              '2. SELECT YOUR CONCERN',
              style: TextStyle(
                color: AppColors.dark,
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _concern,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.medical_information_outlined),
              ),
              items: _concerns.map((item) {
                return DropdownMenuItem(
                  value: item,
                  child: Text(item),
                );
              }).toList(),
              onChanged: _loading
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() => _concern = value);
                      }
                    },
            ),
            const SizedBox(height: 18),
            const Text(
              '3. RECORD YOUR OBSERVATIONS',
              style: TextStyle(
                color: AppColors.dark,
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _notesController,
              enabled: !_loading,
              minLines: 3,
              maxLines: 5,
              maxLength: 1000,
              decoration: const InputDecoration(
                hintText: 'Describe what you have noticed...',
                alignLabelWithHint: true,
                prefixIcon: Padding(
                  padding: EdgeInsets.only(bottom: 55),
                  child: Icon(Icons.notes_rounded),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8EC),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFF0E1C3)),
              ),
              child: const Text(
                'MEDICAL SAFETY NOTICE\n\n'
                'This feature stores photos and personal observations. It does not diagnose conditions or determine whether an injury is healing. Seek professional medical assessment for concerning changes or emergencies.',
                style: TextStyle(
                  color: Color(0xFF806B3B),
                  fontSize: 12,
                  height: 1.55,
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: _loading ? null : _saveSession,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.teal,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                icon: _loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_rounded),
                label: Text(
                  _loading ? 'Saving...' : 'Save to Injury History',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const InjuryHistoryScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.history_rounded),
              label: const Text('View Injury History'),
            ),
          ],
        ),
      ),
    );
  }
}
