import 'dart:io';

import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/services/preferences_service.dart';

class ReportViewerScreen extends StatefulWidget {
  final String filePath;
  final String fileName;
  final String fileType;
  final Map<String, dynamic>? structuredData;

  const ReportViewerScreen({
    super.key,
    required this.filePath,
    required this.fileName,
    required this.fileType,
    this.structuredData,
  });

  @override
  State<ReportViewerScreen> createState() =>
      _ReportViewerScreenState();
}

class _ReportViewerScreenState extends State<ReportViewerScreen> {
  PdfControllerPinch? _pdfController;
  bool _isPdf = false;
  bool _fileExists = true;
  String? _error;

  @override
  void initState() {
    super.initState();

    final extension = widget.fileName
        .split('.')
        .last
        .toLowerCase();

    _isPdf = extension == 'pdf' ||
        widget.fileType.toLowerCase() == 'pdf';

    _initializeViewer();
  }

  Future<void> _initializeViewer() async {
    try {
      final file = File(widget.filePath);

      if (!await file.exists()) {
        if (mounted) {
          setState(() {
            _fileExists = false;
            _error = 'This report file could not be found.';
          });
        }
        return;
      }

      if (_isPdf) {
        _pdfController = PdfControllerPinch(
          document: PdfDocument.openFile(widget.filePath),
        );
      }

      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Unable to load this report.';
        });
      }
    }
  }

  @override
  void dispose() {
    _pdfController?.dispose();
    super.dispose();
  }

  void _showStructuredResultsSheet(BuildContext context) {
    final rawParams = widget.structuredData?['parameters'];
    if (rawParams is! List) return;

    final params = rawParams
        .whereType<Map<String, dynamic>>()
        .toList();

    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    height: 4,
                    width: 42,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Icon(Icons.biotech_rounded, color: AppColors.teal, size: 24),
                    const SizedBox(width: 10),
                    Text(
                      'Structured Lab Results',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Extracted parameters from OCR text. Review against original report.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                const SizedBox(height: 16),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: params.length,
                    itemBuilder: (ctx, index) {
                      final p = params[index];
                      final testName = p['testName']?.toString() ?? 'Test';
                      final value = p['value']?.toString() ?? '--';
                      final unit = p['unit']?.toString() ?? '';
                      final range = p['referenceRange']?.toString();
                      final needsVerification = p['needsVerification'] == true;
                      final isAbnormal = p['isAbnormal'];

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    testName,
                                    style: TextStyle(
                                      color: Theme.of(context).colorScheme.onSurface,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                if (needsVerification)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFEF3C7),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Text(
                                      'Needs Verification',
                                      style: TextStyle(
                                        color: Color(0xFFB45309),
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  )
                                else if (isAbnormal == true)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFEE2E2),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Text(
                                      'Abnormal',
                                      style: TextStyle(
                                        color: AppColors.red,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  )
                                else if (isAbnormal == false)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFECFDF5),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Text(
                                      'Normal',
                                      style: TextStyle(
                                        color: Color(0xFF059669),
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Text(
                                  '$value $unit',
                                  style: const TextStyle(
                                    color: AppColors.teal,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  'Ref: ${range != null && range.isNotEmpty ? range : 'Not provided'}',
                                  style: const TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final prefs = PreferencesService.instance;
    final lang = prefs.language;

    final hasStructuredData = widget.structuredData != null &&
        widget.structuredData!['parameters'] is List &&
        (widget.structuredData!['parameters'] as List).isNotEmpty;

    return Directionality(
      textDirection: prefs.textDirection,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: AppColors.teal,
          foregroundColor: Colors.white,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            widget.fileName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          actions: [
            if (hasStructuredData)
              IconButton(
                tooltip: 'View Structured Results',
                icon: const Icon(Icons.analytics_outlined),
                onPressed: () => _showStructuredResultsSheet(context),
              ),
          ],
        ),
        body: _buildViewer(lang),
      ),
    );
  }

  Widget _buildViewer(String lang) {
    if (!_fileExists || _error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 56,
                color: AppColors.red,
              ),
              const SizedBox(height: 16),
              Text(
                _error ?? 'Unable to open this report.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.teal,
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  AppStrings.get(lang, 'back'),
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_isPdf) {
      if (_pdfController == null) {
        return const Center(
          child: CircularProgressIndicator(
            color: AppColors.teal,
          ),
        );
      }

      return PdfViewPinch(
        controller: _pdfController!,
        scrollDirection: Axis.vertical,
      );
    }

    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      alignment: Alignment.center,
      child: InteractiveViewer(
        minScale: 0.5,
        maxScale: 5,
        child: Image.file(
          File(widget.filePath),
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Unable to display this image.',
                style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 14, fontWeight: FontWeight.w600),
              ),
            );
          },
        ),
      ),
    );
  }
}
