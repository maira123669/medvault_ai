import 'dart:io';

import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';

import '../../core/constants/app_colors.dart';

class ReportViewerScreen extends StatefulWidget {
  final String filePath;
  final String fileName;
  final String fileType;

  const ReportViewerScreen({
    super.key,
    required this.filePath,
    required this.fileName,
    required this.fileType,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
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
      ),
      body: _buildViewer(),
    );
  }

  Widget _buildViewer() {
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
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.dark,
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
                child: const Text(
                  'Go Back',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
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
      color: const Color(0xFF1E2022),
      alignment: Alignment.center,
      child: InteractiveViewer(
        minScale: 0.5,
        maxScale: 5,
        child: Image.file(
          File(widget.filePath),
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            return const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Unable to display this image.',
                style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
              ),
            );
          },
        ),
      ),
    );
  }
}
