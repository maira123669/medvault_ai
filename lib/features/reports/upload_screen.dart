import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/constants/app_colors.dart';
import 'report_service.dart';

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  final ReportService _reportService = ReportService();
  final TextEditingController _descriptionController = TextEditingController();

  String _selectedCategory = 'Lab Result';
  bool _isSaving = false;
  String? _selectedSource;

  final List<String> _categories = [
    'Lab Result',
    'Prescription',
    'Imaging / X-Ray',
    'Discharge Summary',
    'General',
  ];

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        backgroundColor: isError ? AppColors.red : AppColors.dark,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _handleUpload(
    Future<File?> Function() picker,
    String source,
  ) async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
      _selectedSource = source;
    });

    try {
      final file = await picker();

      if (!mounted) return;

      if (file == null) {
        _showMessage('No file was selected.');
        return;
      }

      // Check for duplicate content before starting OCR.
      final existingReport = await _reportService.findDuplicate(file);

      if (!mounted) return;

      if (existingReport != null) {
        _showMessage(
          'This report is already saved: $existingReport',
          isError: true,
        );
        return;
      }

      _showMessage('Reading your report...');

      OcrResult ocrResult;

      try {
        ocrResult = await _reportService.extractText(file);
      } catch (error) {
        debugPrint('OCR error: $error');

        ocrResult = const OcrResult(text: '', status: 'failed');
      }

      if (!mounted) return;

      final fileName = file.path.split(Platform.pathSeparator).last;

      final reviewedText = await _showOcrReview(
        initialText: ocrResult.text,
        status: ocrResult.status,
        pagesProcessed: ocrResult.pagesProcessed,
      );

      if (!mounted) return;

      if (reviewedText == null) {
        _showMessage('Report upload cancelled.');
        return;
      }

      final reportId = await _reportService.saveReport(
        source: file,
        originalName: fileName,
        category: _selectedCategory,
        description: _descriptionController.text.trim(),
        extractedText: reviewedText,
        ocrStatus: ocrResult.status,
      );

      if (!mounted) return;

      debugPrint('MedVault report saved: $reportId');

      _showMessage('Report and extracted text saved successfully.');
      Navigator.pop(context, true);
    } catch (error, stackTrace) {
      debugPrint('Report upload error: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (mounted) {
        if (error is DuplicateReportException) {
          _showMessage(
            'This report is already saved: ${error.existingFileName}',
            isError: true,
          );
        } else {
          _showMessage(
            'Unable to save the report. Please try again.',
            isError: true,
          );
        }
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _selectedSource = null;
        });
      }
    }
  }

  Future<String?> _showOcrReview({
    required String initialText,
    required String status,
    required int pagesProcessed,
  }) async {
    final controller = TextEditingController(text: initialText);

    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Text(
            'Review Extracted OCR Text',
            style: TextStyle(
              color: AppColors.dark,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.pale,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.document_scanner_rounded,
                          color: AppColors.teal,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            status == 'success'
                                ? 'Text extracted. Please check it carefully before saving.'
                                : status == 'no_text'
                                ? 'No readable text was detected. You can still save the original document.'
                                : 'Text extraction was unsuccessful. You can still save the original document and add text manually.',
                            style: const TextStyle(
                              color: AppColors.dark,
                              fontSize: 13,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (pagesProcessed > 0) ...[
                    const SizedBox(height: 10),
                    Text(
                      '$pagesProcessed page(s) processed.',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  const Text(
                    'Extracted Report Content',
                    style: TextStyle(
                      color: AppColors.dark,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: controller,
                    minLines: 8,
                    maxLines: 14,
                    maxLength: 40000,
                    textCapitalization: TextCapitalization.sentences,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.dark,
                      height: 1.5,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Extracted text will appear here...',
                      filled: true,
                      fillColor: const Color(0xFFF8FBFA),
                      alignLabelWithHint: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(13),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(13),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(13),
                        borderSide: const BorderSide(
                          color: AppColors.teal,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'OCR can misread medical names, numbers, units and dates. Compare this text with the original report before relying on it.',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.teal,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, controller.text.trim());
              },
              child: const Text(
                'Save Report',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );

    controller.dispose();
    return result;
  }

  Future<void> _showImageOptions() async {
    if (_isSaving) return;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 4,
                  width: 42,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Choose Image Source',
                  style: TextStyle(
                    color: AppColors.dark,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _sourceOption(
                        icon: Icons.camera_alt_rounded,
                        title: 'Camera',
                        subtitle: 'Take a new photo',
                        onTap: () {
                          Navigator.pop(sheetContext);
                          _handleUpload(
                            () => _reportService.pickImageFile(
                              ImageSource.camera,
                            ),
                            'Camera',
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _sourceOption(
                        icon: Icons.photo_library_rounded,
                        title: 'Gallery',
                        subtitle: 'Choose an image',
                        onTap: () {
                          Navigator.pop(sheetContext);
                          _handleUpload(
                            () => _reportService.pickImageFile(
                              ImageSource.gallery,
                            ),
                            'Gallery',
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sourceOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 10),
        decoration: BoxDecoration(
          color: AppColors.pale,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColors.teal, size: 32),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(
                color: AppColors.dark,
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.pale,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: const SizedBox.shrink(),
        leading: IconButton(
          onPressed: _isSaving ? null : () => Navigator.maybePop(context),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            _buildIntroCard(),
            const SizedBox(height: 24),
            _sectionTitle('REPORT TYPE'),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _selectedCategory,
              style: const TextStyle(
                fontSize: 15,
                color: AppColors.dark,
                fontWeight: FontWeight.w600,
              ),
              decoration: const InputDecoration(
                prefixIcon: Icon(
                  Icons.category_outlined,
                  color: AppColors.teal,
                ),
                hintText: 'Select report category',
              ),
              items: _categories.map((category) {
                return DropdownMenuItem<String>(
                  value: category,
                  child: Text(category),
                );
              }).toList(),
              onChanged: _isSaving
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() => _selectedCategory = value);
                      }
                    },
            ),
            const SizedBox(height: 22),
            _sectionTitle('REPORT DETAILS'),
            const SizedBox(height: 10),
            TextFormField(
              controller: _descriptionController,
              enabled: !_isSaving,
              maxLines: 3,
              maxLength: 250,
              textCapitalization: TextCapitalization.sentences,
              style: const TextStyle(fontSize: 14, color: AppColors.dark),
              decoration: const InputDecoration(
                hintText: 'Example: Blood test report from December 2026',
                alignLabelWithHint: true,
                prefixIcon: Padding(
                  padding: EdgeInsets.only(bottom: 48),
                  child: Icon(Icons.notes_rounded, color: AppColors.teal),
                ),
              ),
            ),
            const SizedBox(height: 18),
            _sectionTitle('CHOOSE YOUR FILE'),
            const SizedBox(height: 6),
            const Text(
              'Take a photo, choose an image, or select a PDF report.',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 14),
            _buildUploadOption(
              icon: Icons.picture_as_pdf_rounded,
              iconColor: const Color(0xFFD9534F),
              title: 'Upload PDF',
              subtitle: 'Choose a PDF from your device',
              buttonText: 'Browse Files',
              isLoading: _selectedSource == 'PDF / File',
              onTap: () {
                _handleUpload(_reportService.pickReportFile, 'PDF / File');
              },
            ),
            const SizedBox(height: 12),
            _buildUploadOption(
              icon: Icons.image_rounded,
              iconColor: AppColors.teal,
              title: 'Upload Image',
              subtitle: 'Choose a photo or scan a report',
              buttonText: 'Choose Image',
              isLoading:
                  _selectedSource == 'Camera' || _selectedSource == 'Gallery',
              onTap: _showImageOptions,
            ),
            const SizedBox(height: 24),
            _buildPrivacyNote(),
            const SizedBox(height: 20),
            if (_isSaving)
              const Column(
                children: [
                  CircularProgressIndicator(color: AppColors.teal),
                  SizedBox(height: 10),
                  Text(
                    'Processing your report...',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: AppColors.dark,
        fontSize: 16,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.3,
      ),
    );
  }

  Widget _buildIntroCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 2),
      padding: const EdgeInsets.fromLTRB(2, 8, 2, 18),
      decoration: const BoxDecoration(
        color: Color(0xFFEFFFFB),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Upload Report',
            style: TextStyle(
              color: AppColors.dark,
              fontSize: 24,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Scan or pick a medical report for your vault',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUploadOption({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String buttonText,
    required bool isLoading,
    required VoidCallback onTap,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: iconColor, size: 26),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.dark,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: _isSaving ? null : onTap,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.teal,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              visualDensity: VisualDensity.compact,
            ),
            child: isLoading
                ? const SizedBox(
                    height: 16,
                    width: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    buttonText,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrivacyNote() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF0),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF0E5C7)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: Color(0xFF9B792D), size: 21),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Only upload medical documents you are authorized to store. '
              'Keep your device protected and avoid sharing sensitive '
              'health information with people you do not trust.',
              style: TextStyle(
                color: Color(0xFF806B3B),
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
