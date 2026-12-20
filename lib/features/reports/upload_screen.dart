import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cunning_document_scanner/cunning_document_scanner.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/services/preferences_service.dart';
import '../../core/services/report_service.dart';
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

  String _uploadText(String en, String roman, String urdu) {
    return en;
  }

  String _categoryText(String category) {
    switch (category) {
      case 'Lab Result':
        return _uploadText(
          'Lab Result',
          'Lab test ki report',
          'Ãƒâ„¢Ã¢â‚¬Å¾Ãƒâ€ºÃ…â€™ÃƒËœÃ‚Â¨ÃƒËœÃ‚Â§ÃƒËœÃ‚Â±Ãƒâ„¢Ã‚Â¹ÃƒËœÃ‚Â±Ãƒâ€ºÃ…â€™ ÃƒËœÃ‚Â±Ãƒâ„¢Ã‚Â¾Ãƒâ„¢Ã‹â€ ÃƒËœÃ‚Â±Ãƒâ„¢Ã‚Â¹',
        );
      case 'Prescription':
        return _uploadText(
          'Prescription',
          'Doctor ka nuskha',
          'ÃƒÅ¡Ã‹â€ ÃƒËœÃ‚Â§ÃƒÅ¡Ã‚Â©Ãƒâ„¢Ã‚Â¹ÃƒËœÃ‚Â± ÃƒÅ¡Ã‚Â©ÃƒËœÃ‚Â§ Ãƒâ„¢Ã¢â‚¬Â ÃƒËœÃ‚Â³ÃƒËœÃ‚Â®Ãƒâ€ºÃ‚Â',
        );
      case 'Imaging / X-Ray':
        return _uploadText(
          'Imaging / X-Ray',
          'Imaging / X-Ray report',
          'ÃƒËœÃ‚Â§Ãƒâ„¢Ã¢â‚¬Â¦Ãƒâ€ºÃ…â€™ÃƒËœÃ‚Â¬Ãƒâ„¢Ã¢â‚¬Â ÃƒÅ¡Ã‚Â¯ / ÃƒËœÃ‚Â§Ãƒâ€ºÃ…â€™ÃƒÅ¡Ã‚Â©ÃƒËœÃ‚Â³ÃƒËœÃ‚Â±Ãƒâ€ºÃ¢â‚¬â„¢ ÃƒËœÃ‚Â±Ãƒâ„¢Ã‚Â¾Ãƒâ„¢Ã‹â€ ÃƒËœÃ‚Â±Ãƒâ„¢Ã‚Â¹',
        );
      case 'Discharge Summary':
        return _uploadText(
          'Discharge Summary',
          'Hospital discharge ki tafseel',
          'Ãƒâ€ºÃ‚ÂÃƒËœÃ‚Â³Ãƒâ„¢Ã‚Â¾ÃƒËœÃ‚ÂªÃƒËœÃ‚Â§Ãƒâ„¢Ã¢â‚¬Å¾ ÃƒËœÃ‚Â³Ãƒâ€ºÃ¢â‚¬â„¢ ÃƒÅ¡Ã‹â€ ÃƒËœÃ‚Â³ÃƒÅ¡Ã¢â‚¬Â ÃƒËœÃ‚Â§ÃƒËœÃ‚Â±ÃƒËœÃ‚Â¬ ÃƒÅ¡Ã‚Â©Ãƒâ€ºÃ…â€™ ÃƒËœÃ‚ÂªÃƒâ„¢Ã‚ÂÃƒËœÃ‚ÂµÃƒâ€ºÃ…â€™Ãƒâ„¢Ã¢â‚¬Å¾',
        );
      default:
        return _uploadText(
          'General',
          'Aam report',
          'ÃƒËœÃ‚Â¹ÃƒËœÃ‚Â§Ãƒâ„¢Ã¢â‚¬Â¦ ÃƒËœÃ‚Â±Ãƒâ„¢Ã‚Â¾Ãƒâ„¢Ã‹â€ ÃƒËœÃ‚Â±Ãƒâ„¢Ã‚Â¹',
        );
    }
  }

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
    final prefs = PreferencesService.instance;
    final lang = prefs.language;

    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Theme.of(context).cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Text(
            _uploadText(
              'Review Extracted OCR Text',
              'OCR se nikala gaya text check karein',
              'OCR ÃƒËœÃ‚Â³Ãƒâ€ºÃ¢â‚¬â„¢ ÃƒËœÃ‚Â­ÃƒËœÃ‚Â§ÃƒËœÃ‚ÂµÃƒâ„¢Ã¢â‚¬Å¾ ÃƒËœÃ‚Â´ÃƒËœÃ‚Â¯Ãƒâ€ºÃ‚Â Ãƒâ„¢Ã¢â‚¬Â¦ÃƒËœÃ‚ÂªÃƒâ„¢Ã¢â‚¬Â  ÃƒÅ¡Ã‚Â©ÃƒËœÃ‚Â§ ÃƒËœÃ‚Â¬ÃƒËœÃ‚Â§ÃƒËœÃ‚Â¦ÃƒËœÃ‚Â²Ãƒâ€ºÃ‚Â Ãƒâ„¢Ã¢â‚¬Å¾Ãƒâ€ºÃ…â€™ÃƒÅ¡Ã‚Âº',
            ),
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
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
                                ? _uploadText(
                                    'Text extracted. Please check it carefully before saving.',
                                    'Text nikal liya gaya hai. Save karne se pehle check karein.',
                                    'Ãƒâ„¢Ã¢â‚¬Â¦ÃƒËœÃ‚ÂªÃƒâ„¢Ã¢â‚¬Â  ÃƒËœÃ‚Â­ÃƒËœÃ‚Â§ÃƒËœÃ‚ÂµÃƒâ„¢Ã¢â‚¬Å¾ Ãƒâ€ºÃ‚ÂÃƒâ„¢Ã‹â€  ÃƒÅ¡Ã‚Â¯Ãƒâ€ºÃ…â€™ÃƒËœÃ‚Â§ Ãƒâ€ºÃ‚ÂÃƒâ€ºÃ¢â‚¬â„¢Ãƒâ€ºÃ¢â‚¬Â Ãƒâ„¢Ã¢â‚¬Â¦ÃƒËœÃ‚Â­Ãƒâ„¢Ã‚ÂÃƒâ„¢Ã‹â€ ÃƒËœÃ‚Â¸ ÃƒÅ¡Ã‚Â©ÃƒËœÃ‚Â±Ãƒâ„¢Ã¢â‚¬Â Ãƒâ€ºÃ¢â‚¬â„¢ ÃƒËœÃ‚Â³Ãƒâ€ºÃ¢â‚¬â„¢ Ãƒâ„¢Ã‚Â¾Ãƒâ€ºÃ‚ÂÃƒâ„¢Ã¢â‚¬Å¾Ãƒâ€ºÃ¢â‚¬â„¢ ÃƒËœÃ‚Â§ÃƒËœÃ‚Â³Ãƒâ€ºÃ¢â‚¬â„¢ ÃƒËœÃ‚Â§ÃƒÅ¡Ã¢â‚¬Â ÃƒÅ¡Ã‚Â¾Ãƒâ€ºÃ…â€™ ÃƒËœÃ‚Â·ÃƒËœÃ‚Â±ÃƒËœÃ‚Â­ ÃƒËœÃ‚Â¯Ãƒâ€ºÃ…â€™ÃƒÅ¡Ã‚Â©ÃƒÅ¡Ã‚Â¾ Ãƒâ„¢Ã¢â‚¬Å¾Ãƒâ€ºÃ…â€™ÃƒÅ¡Ã‚ÂºÃƒâ€ºÃ¢â‚¬Â',
                                  )
                                : status == 'no_text'
                                ? _uploadText(
                                    'No readable text was detected. You can still save the original document.',
                                    'Koi parhne wala text nahi mila. Aap original document save kar sakte hain.',
                                    'ÃƒÅ¡Ã‚Â©Ãƒâ„¢Ã‹â€ ÃƒËœÃ‚Â¦Ãƒâ€ºÃ…â€™ Ãƒâ„¢Ã¢â‚¬Å¡ÃƒËœÃ‚Â§ÃƒËœÃ‚Â¨Ãƒâ„¢Ã¢â‚¬Å¾Ãƒâ„¢Ã‚Â Ãƒâ„¢Ã¢â‚¬Â¦ÃƒËœÃ‚Â·ÃƒËœÃ‚Â§Ãƒâ„¢Ã¢â‚¬Å¾ÃƒËœÃ‚Â¹Ãƒâ€ºÃ‚Â Ãƒâ„¢Ã¢â‚¬Â¦ÃƒËœÃ‚ÂªÃƒâ„¢Ã¢â‚¬Â  Ãƒâ„¢Ã¢â‚¬Â Ãƒâ€ºÃ‚ÂÃƒâ€ºÃ…â€™ÃƒÅ¡Ã‚Âº Ãƒâ„¢Ã¢â‚¬Â¦Ãƒâ„¢Ã¢â‚¬Å¾ÃƒËœÃ‚Â§Ãƒâ€ºÃ¢â‚¬Â ÃƒËœÃ‚Â¢Ãƒâ„¢Ã‚Â¾ ÃƒËœÃ‚Â§ÃƒËœÃ‚ÂµÃƒâ„¢Ã¢â‚¬Å¾ ÃƒËœÃ‚Â¯ÃƒËœÃ‚Â³ÃƒËœÃ‚ÂªÃƒËœÃ‚Â§Ãƒâ„¢Ã‹â€ Ãƒâ€ºÃ…â€™ÃƒËœÃ‚Â² Ãƒâ„¢Ã¢â‚¬Â¦ÃƒËœÃ‚Â­Ãƒâ„¢Ã‚ÂÃƒâ„¢Ã‹â€ ÃƒËœÃ‚Â¸ ÃƒÅ¡Ã‚Â©ÃƒËœÃ‚Â± ÃƒËœÃ‚Â³ÃƒÅ¡Ã‚Â©ÃƒËœÃ‚ÂªÃƒâ€ºÃ¢â‚¬â„¢ Ãƒâ€ºÃ‚ÂÃƒâ€ºÃ…â€™ÃƒÅ¡Ã‚ÂºÃƒâ€ºÃ¢â‚¬Â',
                                  )
                                : _uploadText(
                                    'Text extraction was unsuccessful. You can still save the original document and add text manually.',
                                    'Text nahi nikala ja saka. Aap original document save karke text khud likh sakte hain.',
                                    'Ãƒâ„¢Ã¢â‚¬Â¦ÃƒËœÃ‚ÂªÃƒâ„¢Ã¢â‚¬Â  ÃƒËœÃ‚Â­ÃƒËœÃ‚Â§ÃƒËœÃ‚ÂµÃƒâ„¢Ã¢â‚¬Å¾ Ãƒâ„¢Ã¢â‚¬Â Ãƒâ€ºÃ‚ÂÃƒâ€ºÃ…â€™ÃƒÅ¡Ã‚Âº Ãƒâ€ºÃ‚ÂÃƒâ„¢Ã‹â€  ÃƒËœÃ‚Â³ÃƒÅ¡Ã‚Â©ÃƒËœÃ‚Â§Ãƒâ€ºÃ¢â‚¬Â ÃƒËœÃ‚Â¢Ãƒâ„¢Ã‚Â¾ ÃƒËœÃ‚Â§ÃƒËœÃ‚ÂµÃƒâ„¢Ã¢â‚¬Å¾ ÃƒËœÃ‚Â¯ÃƒËœÃ‚Â³ÃƒËœÃ‚ÂªÃƒËœÃ‚Â§Ãƒâ„¢Ã‹â€ Ãƒâ€ºÃ…â€™ÃƒËœÃ‚Â² Ãƒâ„¢Ã¢â‚¬Â¦ÃƒËœÃ‚Â­Ãƒâ„¢Ã‚ÂÃƒâ„¢Ã‹â€ ÃƒËœÃ‚Â¸ ÃƒÅ¡Ã‚Â©ÃƒËœÃ‚Â±ÃƒÅ¡Ã‚Â©Ãƒâ€ºÃ¢â‚¬â„¢ Ãƒâ„¢Ã¢â‚¬Â¦ÃƒËœÃ‚ÂªÃƒâ„¢Ã¢â‚¬Â  ÃƒËœÃ‚Â®Ãƒâ„¢Ã‹â€ ÃƒËœÃ‚Â¯ ÃƒËœÃ‚Â´ÃƒËœÃ‚Â§Ãƒâ„¢Ã¢â‚¬Â¦Ãƒâ„¢Ã¢â‚¬Å¾ ÃƒÅ¡Ã‚Â©ÃƒËœÃ‚Â± ÃƒËœÃ‚Â³ÃƒÅ¡Ã‚Â©ÃƒËœÃ‚ÂªÃƒâ€ºÃ¢â‚¬â„¢ Ãƒâ€ºÃ‚ÂÃƒâ€ºÃ…â€™ÃƒÅ¡Ã‚ÂºÃƒâ€ºÃ¢â‚¬Â',
                                  ),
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
                  Text(
                    _uploadText(
                      'Extracted Report Content',
                      'Nikala gaya report text',
                      'ÃƒËœÃ‚Â­ÃƒËœÃ‚Â§ÃƒËœÃ‚ÂµÃƒâ„¢Ã¢â‚¬Å¾ ÃƒËœÃ‚Â´ÃƒËœÃ‚Â¯Ãƒâ€ºÃ‚Â ÃƒËœÃ‚Â±Ãƒâ„¢Ã‚Â¾Ãƒâ„¢Ã‹â€ ÃƒËœÃ‚Â±Ãƒâ„¢Ã‚Â¹ ÃƒÅ¡Ã‚Â©ÃƒËœÃ‚Â§ Ãƒâ„¢Ã¢â‚¬Â¦ÃƒËœÃ‚ÂªÃƒâ„¢Ã¢â‚¬Â ',
                    ),
                    style: TextStyle(
                      color: AppColors.muted,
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
                    style: TextStyle(
                      fontSize: 13,
                      color: Theme.of(context).colorScheme.onSurface,
                      height: 1.5,
                    ),
                    decoration: InputDecoration(
                      hintText: _uploadText(
                        'Extracted text will appear here...',
                        'Nikala gaya text yahan nazar aaye ga...',
                        'ÃƒËœÃ‚Â­ÃƒËœÃ‚Â§ÃƒËœÃ‚ÂµÃƒâ„¢Ã¢â‚¬Å¾ ÃƒËœÃ‚Â´ÃƒËœÃ‚Â¯Ãƒâ€ºÃ‚Â Ãƒâ„¢Ã¢â‚¬Â¦ÃƒËœÃ‚ÂªÃƒâ„¢Ã¢â‚¬Â  Ãƒâ€ºÃ…â€™Ãƒâ€ºÃ‚ÂÃƒËœÃ‚Â§ÃƒÅ¡Ã‚Âº ÃƒËœÃ‚Â¸ÃƒËœÃ‚Â§Ãƒâ€ºÃ‚ÂÃƒËœÃ‚Â± Ãƒâ€ºÃ‚ÂÃƒâ„¢Ã‹â€ ÃƒÅ¡Ã‚Â¯ÃƒËœÃ‚Â§...',
                      ),
                      filled: true,
                      fillColor: Theme.of(context).scaffoldBackgroundColor,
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
                  Text(
                    _uploadText(
                      'OCR can misread medical names, numbers, units and dates. Compare this text with the original report before relying on it.',
                      'OCR medical names, numbers, units aur dates ghalat parh sakta hai. Is text ko original report se milayein.',
                      'OCR ÃƒËœÃ‚Â·ÃƒËœÃ‚Â¨Ãƒâ€ºÃ…â€™ Ãƒâ„¢Ã¢â‚¬Â ÃƒËœÃ‚Â§Ãƒâ„¢Ã¢â‚¬Â¦ÃƒËœÃ…â€™ ÃƒËœÃ‚Â§ÃƒËœÃ‚Â¹ÃƒËœÃ‚Â¯ÃƒËœÃ‚Â§ÃƒËœÃ‚Â¯ÃƒËœÃ…â€™ ÃƒËœÃ‚Â§ÃƒÅ¡Ã‚Â©ÃƒËœÃ‚Â§ÃƒËœÃ‚Â¦Ãƒâ€ºÃ…â€™ÃƒËœÃ‚Â§ÃƒÅ¡Ã‚Âº ÃƒËœÃ‚Â§Ãƒâ„¢Ã‹â€ ÃƒËœÃ‚Â± ÃƒËœÃ‚ÂªÃƒËœÃ‚Â§ÃƒËœÃ‚Â±Ãƒâ€ºÃ…â€™ÃƒËœÃ‚Â®Ãƒâ€ºÃ…â€™ÃƒÅ¡Ã‚Âº ÃƒËœÃ‚ÂºÃƒâ„¢Ã¢â‚¬Å¾ÃƒËœÃ‚Â· Ãƒâ„¢Ã‚Â¾ÃƒÅ¡Ã¢â‚¬ËœÃƒÅ¡Ã‚Â¾ ÃƒËœÃ‚Â³ÃƒÅ¡Ã‚Â©ÃƒËœÃ‚ÂªÃƒËœÃ‚Â§ Ãƒâ€ºÃ‚ÂÃƒâ€ºÃ¢â‚¬â„¢Ãƒâ€ºÃ¢â‚¬Â ÃƒËœÃ‚Â§ÃƒËœÃ‚Â³ Ãƒâ„¢Ã¢â‚¬Â¦ÃƒËœÃ‚ÂªÃƒâ„¢Ã¢â‚¬Â  ÃƒÅ¡Ã‚Â©Ãƒâ„¢Ã‹â€  ÃƒËœÃ‚Â§ÃƒËœÃ‚ÂµÃƒâ„¢Ã¢â‚¬Å¾ ÃƒËœÃ‚Â±Ãƒâ„¢Ã‚Â¾Ãƒâ„¢Ã‹â€ ÃƒËœÃ‚Â±Ãƒâ„¢Ã‚Â¹ ÃƒËœÃ‚Â³Ãƒâ€ºÃ¢â‚¬â„¢ ÃƒËœÃ‚Â¶ÃƒËœÃ‚Â±Ãƒâ„¢Ã‹â€ ÃƒËœÃ‚Â± Ãƒâ„¢Ã¢â‚¬Â¦Ãƒâ„¢Ã¢â‚¬Å¾ÃƒËœÃ‚Â§ÃƒËœÃ‚Â¦Ãƒâ€ºÃ…â€™ÃƒÅ¡Ã‚ÂºÃƒâ€ºÃ¢â‚¬Â',
                    ),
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
              child: Text(
                AppStrings.get(lang, 'cancel'),
                style: const TextStyle(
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
              child: Text(
                AppStrings.get(lang, 'save'),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );

    controller.dispose();
    return result;
  }

  Future<void> _scanDocument() async {
    if (_isSaving) return;

    try {
      final result = await CunningDocumentScanner.scanDocuments(
        noOfPages: 10,
        output: ScanOutput.pdf,
      );

      if (!mounted) return;

      final pdfPath = result?.pdf;
      if (pdfPath == null || pdfPath.isEmpty) return;

      await _handleUpload(
        () async => File(pdfPath),
        'Document Scanner',
      );
    } catch (e) {
      if (mounted) {
        _showMessage('Document scan failed: $e', isError: true);
      }
    }
  }
  Future<void> _showImageOptions() async {
    if (_isSaving) return;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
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
                Text(
                  _uploadText(
                    'Choose Image Source',
                    'Image ka source chunein',
                    'ÃƒËœÃ‚ÂªÃƒËœÃ‚ÂµÃƒâ„¢Ã‹â€ Ãƒâ€ºÃ…â€™ÃƒËœÃ‚Â± ÃƒÅ¡Ã‚Â©ÃƒËœÃ‚Â§ ÃƒËœÃ‚Â°ÃƒËœÃ‚Â±Ãƒâ€ºÃ…â€™ÃƒËœÃ‚Â¹Ãƒâ€ºÃ‚Â Ãƒâ„¢Ã¢â‚¬Â¦Ãƒâ„¢Ã¢â‚¬Â ÃƒËœÃ‚ÂªÃƒËœÃ‚Â®ÃƒËœÃ‚Â¨ ÃƒÅ¡Ã‚Â©ÃƒËœÃ‚Â±Ãƒâ€ºÃ…â€™ÃƒÅ¡Ã‚Âº',
                  ),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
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
                        title: _uploadText(
                          'Camera',
                          'Camera',
                          'ÃƒÅ¡Ã‚Â©Ãƒâ€ºÃ…â€™Ãƒâ„¢Ã¢â‚¬Â¦ÃƒËœÃ‚Â±Ãƒâ€ºÃ‚Â',
                        ),
                        subtitle: _uploadText(
                          'Take a new photo',
                          'Nayi photo lein',
                          'Ãƒâ„¢Ã¢â‚¬Â ÃƒËœÃ‚Â¦Ãƒâ€ºÃ…â€™ ÃƒËœÃ‚ÂªÃƒËœÃ‚ÂµÃƒâ„¢Ã‹â€ Ãƒâ€ºÃ…â€™ÃƒËœÃ‚Â± Ãƒâ„¢Ã¢â‚¬Å¾Ãƒâ€ºÃ…â€™ÃƒÅ¡Ã‚Âº',
                        ),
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
                        title: _uploadText(
                          'Gallery',
                          'Gallery',
                          'ÃƒÅ¡Ã‚Â¯Ãƒâ€ºÃ…â€™Ãƒâ„¢Ã¢â‚¬Å¾ÃƒËœÃ‚Â±Ãƒâ€ºÃ…â€™',
                        ),
                        subtitle: _uploadText(
                          'Choose an image',
                          'Tasveer chunein',
                          'ÃƒËœÃ‚ÂªÃƒËœÃ‚ÂµÃƒâ„¢Ã‹â€ Ãƒâ€ºÃ…â€™ÃƒËœÃ‚Â± Ãƒâ„¢Ã¢â‚¬Â¦Ãƒâ„¢Ã¢â‚¬Â ÃƒËœÃ‚ÂªÃƒËœÃ‚Â®ÃƒËœÃ‚Â¨ ÃƒÅ¡Ã‚Â©ÃƒËœÃ‚Â±Ãƒâ€ºÃ…â€™ÃƒÅ¡Ã‚Âº',
                        ),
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
    final prefs = PreferencesService.instance;
    final lang = prefs.language;

    return Directionality(
      textDirection: prefs.textDirection,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: Theme.of(context).cardColor,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          title: const SizedBox.shrink(),
          leading: IconButton(
            onPressed: _isSaving ? null : () => Navigator.maybePop(context),
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 19,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              _buildIntroCard(lang),
              const SizedBox(height: 24),
              _sectionTitle('REPORT TYPE', lang),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _selectedCategory,
                style: TextStyle(
                  fontSize: 15,
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
                dropdownColor: Theme.of(context).cardColor,
                decoration: InputDecoration(
                  prefixIcon: Icon(
                    Icons.category_outlined,
                    color: AppColors.teal,
                  ),
                  hintText: _uploadText(
                    'Select report category',
                    'Report ki qism chunein',
                    'ÃƒËœÃ‚Â±Ãƒâ„¢Ã‚Â¾Ãƒâ„¢Ã‹â€ ÃƒËœÃ‚Â±Ãƒâ„¢Ã‚Â¹ ÃƒÅ¡Ã‚Â©Ãƒâ€ºÃ…â€™ Ãƒâ„¢Ã¢â‚¬Å¡ÃƒËœÃ‚Â³Ãƒâ„¢Ã¢â‚¬Â¦ Ãƒâ„¢Ã¢â‚¬Â¦Ãƒâ„¢Ã¢â‚¬Â ÃƒËœÃ‚ÂªÃƒËœÃ‚Â®ÃƒËœÃ‚Â¨ ÃƒÅ¡Ã‚Â©ÃƒËœÃ‚Â±Ãƒâ€ºÃ…â€™ÃƒÅ¡Ã‚Âº',
                  ),
                ),
                items: _categories.map((category) {
                  return DropdownMenuItem<String>(
                    value: category,
                    child: Text(_categoryText(category)),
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
              _sectionTitle('REPORT DETAILS', lang),
              const SizedBox(height: 10),
              TextFormField(
                controller: _descriptionController,
                enabled: !_isSaving,
                maxLines: 3,
                maxLength: 250,
                textCapitalization: TextCapitalization.sentences,
                style: TextStyle(
                  fontSize: 14,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                decoration: InputDecoration(
                  hintText: 'Example: Blood test report from December 2026',
                  alignLabelWithHint: true,
                  prefixIcon: Padding(
                    padding: EdgeInsets.only(bottom: 48),
                    child: Icon(Icons.notes_rounded, color: AppColors.teal),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              _sectionTitle('CHOOSE YOUR FILE', lang),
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
                title: _uploadText(
                  'Upload PDF',
                  'PDF upload karein',
                  'PDF ÃƒËœÃ‚Â§Ãƒâ„¢Ã‚Â¾ Ãƒâ„¢Ã¢â‚¬Å¾Ãƒâ„¢Ã‹â€ ÃƒÅ¡Ã‹â€  ÃƒÅ¡Ã‚Â©ÃƒËœÃ‚Â±Ãƒâ€ºÃ…â€™ÃƒÅ¡Ã‚Âº',
                ),
                subtitle: _uploadText(
                  'Choose a PDF from your device',
                  'Apne device se PDF chunein',
                  'ÃƒËœÃ‚Â§Ãƒâ„¢Ã‚Â¾Ãƒâ„¢Ã¢â‚¬Â Ãƒâ€ºÃ¢â‚¬â„¢ Ãƒâ„¢Ã‚ÂÃƒâ„¢Ã‹â€ Ãƒâ„¢Ã¢â‚¬Â  ÃƒËœÃ‚Â³Ãƒâ€ºÃ¢â‚¬â„¢ PDF Ãƒâ„¢Ã¢â‚¬Â¦Ãƒâ„¢Ã¢â‚¬Â ÃƒËœÃ‚ÂªÃƒËœÃ‚Â®ÃƒËœÃ‚Â¨ ÃƒÅ¡Ã‚Â©ÃƒËœÃ‚Â±Ãƒâ€ºÃ…â€™ÃƒÅ¡Ã‚Âº',
                ),
                buttonText: _uploadText(
                  'Browse Files',
                  'Files chunein',
                  'Ãƒâ„¢Ã‚ÂÃƒËœÃ‚Â§ÃƒËœÃ‚Â¦Ãƒâ„¢Ã¢â‚¬Å¾ Ãƒâ„¢Ã¢â‚¬Â¦Ãƒâ„¢Ã¢â‚¬Â ÃƒËœÃ‚ÂªÃƒËœÃ‚Â®ÃƒËœÃ‚Â¨ ÃƒÅ¡Ã‚Â©ÃƒËœÃ‚Â±Ãƒâ€ºÃ…â€™ÃƒÅ¡Ã‚Âº',
                ),
                isLoading: _selectedSource == 'PDF / File',
                onTap: () {
                  _handleUpload(_reportService.pickReportFile, 'PDF / File');
                },
              ),
              const SizedBox(height: 12),
              _buildUploadOption(
                icon: Icons.image_rounded,
                iconColor: AppColors.teal,
                title: _uploadText(
                  'Upload Image',
                  'Image upload karein',
                  'ÃƒËœÃ‚ÂªÃƒËœÃ‚ÂµÃƒâ„¢Ã‹â€ Ãƒâ€ºÃ…â€™ÃƒËœÃ‚Â± ÃƒËœÃ‚Â§Ãƒâ„¢Ã‚Â¾ Ãƒâ„¢Ã¢â‚¬Å¾Ãƒâ„¢Ã‹â€ ÃƒÅ¡Ã‹â€  ÃƒÅ¡Ã‚Â©ÃƒËœÃ‚Â±Ãƒâ€ºÃ…â€™ÃƒÅ¡Ã‚Âº',
                ),
                subtitle: _uploadText(
                  'Choose a photo or scan a report',
                  'Photo ya report ka scan chunein',
                  'ÃƒËœÃ‚ÂªÃƒËœÃ‚ÂµÃƒâ„¢Ã‹â€ Ãƒâ€ºÃ…â€™ÃƒËœÃ‚Â± Ãƒâ€ºÃ…â€™ÃƒËœÃ‚Â§ ÃƒËœÃ‚Â±Ãƒâ„¢Ã‚Â¾Ãƒâ„¢Ã‹â€ ÃƒËœÃ‚Â±Ãƒâ„¢Ã‚Â¹ ÃƒÅ¡Ã‚Â©ÃƒËœÃ‚Â§ ÃƒËœÃ‚Â§ÃƒËœÃ‚Â³ÃƒÅ¡Ã‚Â©Ãƒâ€ºÃ…â€™Ãƒâ„¢Ã¢â‚¬Â  Ãƒâ„¢Ã¢â‚¬Â¦Ãƒâ„¢Ã¢â‚¬Â ÃƒËœÃ‚ÂªÃƒËœÃ‚Â®ÃƒËœÃ‚Â¨ ÃƒÅ¡Ã‚Â©ÃƒËœÃ‚Â±Ãƒâ€ºÃ…â€™ÃƒÅ¡Ã‚Âº',
                ),
                buttonText: _uploadText(
                  'Choose Image',
                  'Image chunein',
                  'ÃƒËœÃ‚ÂªÃƒËœÃ‚ÂµÃƒâ„¢Ã‹â€ Ãƒâ€ºÃ…â€™ÃƒËœÃ‚Â± Ãƒâ„¢Ã¢â‚¬Â¦Ãƒâ„¢Ã¢â‚¬Â ÃƒËœÃ‚ÂªÃƒËœÃ‚Â®ÃƒËœÃ‚Â¨ ÃƒÅ¡Ã‚Â©ÃƒËœÃ‚Â±Ãƒâ€ºÃ…â€™ÃƒÅ¡Ã‚Âº',
                ),
                isLoading:
                    _selectedSource == 'Camera' || _selectedSource == 'Gallery',
                onTap: _showImageOptions,
              ),
              const SizedBox(height: 12),
              _buildUploadOption(
                icon: Icons.document_scanner_rounded,
                iconColor: AppColors.teal,
                title: 'Scan Document',
                subtitle: 'Scan paper pages and create a PDF',
                buttonText: 'Open Scanner',
                isLoading: _selectedSource == 'Document Scanner',
                onTap: _scanDocument,
              ),
              const SizedBox(height: 24),
              _buildPrivacyNote(),
              const SizedBox(height: 20),
              if (_isSaving)
                Column(
                  children: [
                    CircularProgressIndicator(color: AppColors.teal),
                    SizedBox(height: 10),
                    Text(
                      _uploadText(
                        'Processing your report...',
                        'Aap ki report process ho rahi hai...',
                        'ÃƒËœÃ‚Â¢Ãƒâ„¢Ã‚Â¾ ÃƒÅ¡Ã‚Â©Ãƒâ€ºÃ…â€™ ÃƒËœÃ‚Â±Ãƒâ„¢Ã‚Â¾Ãƒâ„¢Ã‹â€ ÃƒËœÃ‚Â±Ãƒâ„¢Ã‚Â¹ Ãƒâ„¢Ã‚Â¾ÃƒËœÃ‚Â± ÃƒÅ¡Ã‚Â©ÃƒËœÃ‚Â§ÃƒËœÃ‚Â±ÃƒËœÃ‚Â±Ãƒâ„¢Ã‹â€ ÃƒËœÃ‚Â§ÃƒËœÃ‚Â¦Ãƒâ€ºÃ…â€™ Ãƒâ€ºÃ‚ÂÃƒâ„¢Ã‹â€  ÃƒËœÃ‚Â±Ãƒâ€ºÃ‚ÂÃƒâ€ºÃ…â€™ Ãƒâ€ºÃ‚ÂÃƒâ€ºÃ¢â‚¬â„¢...',
                      ),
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
      ),
    );
  }

  Widget _sectionTitle(String title, String lang) {
    return Text(
      title,
      style: TextStyle(
        color: Theme.of(context).colorScheme.onSurface,
        fontSize: 16,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.3,
      ),
    );
  }

  Widget _buildIntroCard(String lang) {
    return Container(
      margin: const EdgeInsets.only(bottom: 2),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.get(lang, 'upload_report'),
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 24,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            AppStrings.get(lang, 'upload_subtitle'),
            style: const TextStyle(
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
        color: Theme.of(context).cardColor,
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
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: Color(0xFF9B792D), size: 21),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              _uploadText(
                'Only upload medical documents you are authorized to store. Keep your device protected and avoid sharing sensitive health information with people you do not trust.',
                'Sirf woh medical documents upload karein jinhein save karne ki ijazat hai. Apne device ko mehfooz rakhein aur zaati maloomat ghair bharosemand logon se share na karein.',
                'ÃƒËœÃ‚ÂµÃƒËœÃ‚Â±Ãƒâ„¢Ã‚Â Ãƒâ„¢Ã‹â€ Ãƒâ€ºÃ‚Â ÃƒËœÃ‚Â·ÃƒËœÃ‚Â¨Ãƒâ€ºÃ…â€™ ÃƒËœÃ‚Â¯ÃƒËœÃ‚Â³ÃƒËœÃ‚ÂªÃƒËœÃ‚Â§Ãƒâ„¢Ã‹â€ Ãƒâ€ºÃ…â€™ÃƒËœÃ‚Â²ÃƒËœÃ‚Â§ÃƒËœÃ‚Âª ÃƒËœÃ‚Â§Ãƒâ„¢Ã‚Â¾ Ãƒâ„¢Ã¢â‚¬Å¾Ãƒâ„¢Ã‹â€ ÃƒÅ¡Ã‹â€  ÃƒÅ¡Ã‚Â©ÃƒËœÃ‚Â±Ãƒâ€ºÃ…â€™ÃƒÅ¡Ã‚Âº ÃƒËœÃ‚Â¬Ãƒâ„¢Ã¢â‚¬Â Ãƒâ€ºÃ‚ÂÃƒâ€ºÃ…â€™ÃƒÅ¡Ã‚Âº Ãƒâ„¢Ã¢â‚¬Â¦ÃƒËœÃ‚Â­Ãƒâ„¢Ã‚ÂÃƒâ„¢Ã‹â€ ÃƒËœÃ‚Â¸ ÃƒÅ¡Ã‚Â©ÃƒËœÃ‚Â±Ãƒâ„¢Ã¢â‚¬Â Ãƒâ€ºÃ¢â‚¬â„¢ ÃƒÅ¡Ã‚Â©Ãƒâ€ºÃ…â€™ ÃƒËœÃ‚Â¢Ãƒâ„¢Ã‚Â¾ ÃƒÅ¡Ã‚Â©Ãƒâ„¢Ã‹â€  ÃƒËœÃ‚Â§ÃƒËœÃ‚Â¬ÃƒËœÃ‚Â§ÃƒËœÃ‚Â²ÃƒËœÃ‚Âª Ãƒâ€ºÃ‚ÂÃƒâ€ºÃ¢â‚¬â„¢Ãƒâ€ºÃ¢â‚¬Â ÃƒËœÃ‚Â§Ãƒâ„¢Ã‚Â¾Ãƒâ„¢Ã¢â‚¬Â Ãƒâ€ºÃ¢â‚¬â„¢ Ãƒâ„¢Ã‚ÂÃƒâ„¢Ã‹â€ Ãƒâ„¢Ã¢â‚¬Â  ÃƒÅ¡Ã‚Â©Ãƒâ„¢Ã‹â€  Ãƒâ„¢Ã¢â‚¬Â¦ÃƒËœÃ‚Â­Ãƒâ„¢Ã‚ÂÃƒâ„¢Ã‹â€ ÃƒËœÃ‚Â¸ ÃƒËœÃ‚Â±ÃƒÅ¡Ã‚Â©ÃƒÅ¡Ã‚Â¾Ãƒâ€ºÃ…â€™ÃƒÅ¡Ã‚Âº ÃƒËœÃ‚Â§Ãƒâ„¢Ã‹â€ ÃƒËœÃ‚Â± ÃƒËœÃ‚ÂµÃƒËœÃ‚Â­ÃƒËœÃ‚Âª ÃƒÅ¡Ã‚Â©Ãƒâ€ºÃ…â€™ ÃƒËœÃ‚Â°ÃƒËœÃ‚Â§ÃƒËœÃ‚ÂªÃƒâ€ºÃ…â€™ Ãƒâ„¢Ã¢â‚¬Â¦ÃƒËœÃ‚Â¹Ãƒâ„¢Ã¢â‚¬Å¾Ãƒâ„¢Ã‹â€ Ãƒâ„¢Ã¢â‚¬Â¦ÃƒËœÃ‚Â§ÃƒËœÃ‚Âª ÃƒËœÃ‚ÂºÃƒâ€ºÃ…â€™ÃƒËœÃ‚Â± Ãƒâ„¢Ã¢â‚¬Â¦ÃƒËœÃ‚Â¹ÃƒËœÃ‚ÂªÃƒËœÃ‚Â¨ÃƒËœÃ‚Â± Ãƒâ„¢Ã¢â‚¬Å¾Ãƒâ„¢Ã‹â€ ÃƒÅ¡Ã‚Â¯Ãƒâ„¢Ã‹â€ ÃƒÅ¡Ã‚Âº ÃƒÅ¡Ã‚Â©Ãƒâ€ºÃ¢â‚¬â„¢ ÃƒËœÃ‚Â³ÃƒËœÃ‚Â§ÃƒËœÃ‚ÂªÃƒÅ¡Ã‚Â¾ ÃƒËœÃ‚Â´Ãƒâ€ºÃ…â€™ÃƒËœÃ‚Â¦ÃƒËœÃ‚Â± Ãƒâ„¢Ã¢â‚¬Â Ãƒâ€ºÃ‚Â ÃƒÅ¡Ã‚Â©ÃƒËœÃ‚Â±Ãƒâ€ºÃ…â€™ÃƒÅ¡Ã‚ÂºÃƒâ€ºÃ¢â‚¬Â',
              ),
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


