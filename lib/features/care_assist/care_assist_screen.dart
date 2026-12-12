import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/constants/app_colors.dart';
import 'doctor_summary_pdf_screen.dart';

class CareAssistScreen extends StatefulWidget {
  const CareAssistScreen({super.key});

  @override
  State<CareAssistScreen> createState() => _CareAssistScreenState();
}

class _CareAssistScreenState extends State<CareAssistScreen> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _durationController = TextEditingController();
  final TextEditingController _symptomsController = TextEditingController();

  File? _image;
  bool _checking = false;

  String _quality = 'No photo selected.';
  String _qualityStatus = 'none';
  String _concern = 'Skin or visible concern';

  final List<String> _concerns = [
    'Skin or visible concern',
    'Hand or finger concern',
    'Swelling',
    'Wound or irritation',
    'Other concern',
  ];

  @override
  void dispose() {
    _durationController.dispose();
    _symptomsController.dispose();
    super.dispose();
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(value),
        backgroundColor: AppColors.dark,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? selected = await _picker.pickImage(
        source: source,
        imageQuality: 85,
      );

      if (!mounted || selected == null) return;

      setState(() {
        _image = File(selected.path);
        _checking = true;
        _quality = 'Checking basic photo quality...';
        _qualityStatus = 'checking';
      });

      final result = await _checkQuality(await selected.readAsBytes());

      if (!mounted) return;

      setState(() {
        _checking = false;
        _quality = result.$2;
        _qualityStatus = result.$1;
      });
    } catch (error) {
      debugPrint('Care Assist photo error: $error');
      if (!mounted) return;

      setState(() {
        _checking = false;
        _qualityStatus = 'error';
        _quality = 'Unable to check this photo. Please try another.';
      });
    }
  }

  Future<(String, String)> _checkQuality(List<int> bytes) async {
    ui.Codec? codec;
    ui.Image? image;

    try {
      codec = await ui.instantiateImageCodec(
        Uint8List.fromList(bytes),
        targetWidth: 256,
      );

      final frame = await codec.getNextFrame();
      image = frame.image;

      final data = await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );

      if (data == null) {
        return ('error', 'Could not read this photo.');
      }

      final pixels = data.buffer.asUint8List();
      final width = image.width;
      final height = image.height;

      if (width < 3 || height < 3) {
        return ('invalid', 'Image is too small. Please take another photo.');
      }

      final gray = List<double>.filled(width * height, 0);
      double brightness = 0;

      for (int i = 0; i < width * height; i++) {
        final p = i * 4;
        final value = 0.299 * pixels[p] +
            0.587 * pixels[p + 1] +
            0.114 * pixels[p + 2];

        gray[i] = value;
        brightness += value;
      }

      brightness /= width * height;

      double sum = 0;
      double squareSum = 0;
      int count = 0;

      for (int y = 1; y < height - 1; y++) {
        for (int x = 1; x < width - 1; x++) {
          final i = y * width + x;

          final value = gray[i - width] +
              gray[i + width] +
              gray[i - 1] +
              gray[i + 1] -
              4 * gray[i];

          sum += value;
          squareSum += value * value;
          count++;
        }
      }

      final mean = sum / count;
      final sharpness = squareSum / count - mean * mean;

      if (brightness < 45) {
        return ('dark', 'Photo appears dark. Try better lighting.');
      }

      if (sharpness < 20) {
        return ('blurry', 'Photo may be blurry. Hold the camera steady and retry.');
      }

      return (
        'passed',
        'Basic photo checks passed. Please review the photo yourself.'
      );
    } catch (error) {
      debugPrint('Photo check error: $error');
      return ('error', 'Photo quality could not be checked.');
    } finally {
      image?.dispose();
      codec?.dispose();
    }
  }

  String _summary() {
    final duration = _durationController.text.trim();
    final symptoms = _symptomsController.text.trim();

    return '''
MEDVAULT AI — CARE ASSIST SUMMARY

Concern: $_concern
Duration: ${duration.isEmpty ? 'Not provided' : duration}

Symptoms and observations:
${symptoms.isEmpty ? 'Not provided' : symptoms}

Photo attached: ${_image == null ? 'No' : 'Yes'}
Photo quality feedback: $_quality

IMPORTANT:
This summary records the information provided by the user.
It is not a diagnosis or treatment recommendation.
A qualified healthcare professional should assess the concern.
'''.trim();
  }

  Future<void> _copySummary() async {
    if (_image == null && _symptomsController.text.trim().isEmpty) {
      _message('Add a photo or symptom notes first.');
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DoctorSummaryPdfScreen(
          summary: _summary(),
          imagePath: _image?.path,
        ),
      ),
    );
  }

  Color get _qualityColor {
    if (_qualityStatus == 'passed') return Colors.green.shade700;
    if (['dark', 'blurry', 'invalid', 'error'].contains(_qualityStatus)) {
      return AppColors.red;
    }
    return AppColors.muted;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'AI Care Assist',
          style: TextStyle(
            color: AppColors.dark,
            fontWeight: FontWeight.w800,
          ),
        ),
        backgroundColor: AppColors.pale,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: const IconThemeData(color: AppColors.dark),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
          children: [
            _introCard(),
            const SizedBox(height: 22),
            _heading('1. ADD A PHOTO'),
            const SizedBox(height: 10),
            _photoCard(),
            const SizedBox(height: 22),
            _heading('2. DESCRIBE YOUR CONCERN'),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _concern,
              decoration: const InputDecoration(
                prefixIcon: Icon(
                  Icons.medical_information_outlined,
                  color: AppColors.teal,
                ),
              ),
              items: _concerns.map((item) {
                return DropdownMenuItem(value: item, child: Text(item));
              }).toList(),
              onChanged: (value) {
                if (value != null) setState(() => _concern = value);
              },
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _durationController,
              decoration: const InputDecoration(
                labelText: 'How long has this been happening?',
                hintText: 'Example: Since yesterday',
                prefixIcon: Icon(
                  Icons.calendar_today_outlined,
                  color: AppColors.teal,
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _symptomsController,
              minLines: 4,
              maxLines: 6,
              maxLength: 1000,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Symptoms and observations',
                hintText: 'Describe what you noticed and when it started...',
                alignLabelWithHint: true,
                prefixIcon: Padding(
                  padding: EdgeInsets.only(bottom: 65),
                  child: Icon(Icons.notes_rounded, color: AppColors.teal),
                ),
              ),
            ),
            const SizedBox(height: 18),
            _safetyCard(),
            const SizedBox(height: 22),
            SizedBox(
              height: 54,
              child: FilledButton.icon(
                onPressed: _checking ? null : _copySummary,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.teal,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                icon: const Icon(Icons.copy_rounded),
                label: const Text(
                  'Create Doctor Summary',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Care Assist checks basic photo quality and organizes your notes. '
              'It does not identify diseases, diagnose conditions, or recommend medicines.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _introCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFEFFFFB),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.health_and_safety_rounded,
            color: AppColors.teal,
            size: 38,
          ),
          SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your Care Companion',
                  style: TextStyle(
                    color: AppColors.dark,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Record your concern and prepare useful notes for a healthcare professional.',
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
    );
  }

  Widget _heading(String value) {
    return Text(
      value,
      style: const TextStyle(
        color: AppColors.dark,
        fontWeight: FontWeight.w900,
        fontSize: 14,
      ),
    );
  }

  Widget _photoCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_image != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.file(
                _image!,
                height: 210,
                fit: BoxFit.cover,
              ),
            )
          else
            Container(
              height: 145,
              decoration: BoxDecoration(
                color: AppColors.pale,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_a_photo_outlined,
                    color: AppColors.teal,
                    size: 38,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'No photo selected',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _checking ? null : () => _pickImage(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('Camera'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _checking ? null : () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Gallery'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_checking)
                const SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.teal,
                  ),
                )
              else
                Icon(
                  _qualityStatus == 'passed'
                      ? Icons.check_circle_outline_rounded
                      : Icons.info_outline_rounded,
                  color: _qualityColor,
                  size: 19,
                ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _quality,
                  style: TextStyle(
                    color: _qualityColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (_image != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _checking
                    ? null
                    : () {
                        setState(() {
                          _image = null;
                          _qualityStatus = 'none';
                          _quality = 'No photo selected.';
                        });
                      },
                child: const Text('Remove photo'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _safetyCard() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8EC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF0E1C3)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: Color(0xFF9B792D),
              ),
              SizedBox(width: 8),
              Text(
                'Important safety information',
                style: TextStyle(
                  color: AppColors.dark,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(
            'Photo checks cannot assess a medical condition. For trouble breathing, chest pain, severe bleeding, fainting, sudden confusion, or a rapidly worsening problem, seek emergency medical help immediately. Otherwise, arrange assessment by a qualified healthcare professional.',
            style: TextStyle(
              color: Color(0xFF806B3B),
              fontSize: 12,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }
}



