import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/constants/app_colors.dart';
import '../../core/services/report_service.dart';

class DoctorSummaryPdfScreen extends StatefulWidget {
  final String summary;
  final String? imagePath;

  const DoctorSummaryPdfScreen({
    super.key,
    required this.summary,
    this.imagePath,
  });

  @override
  State<DoctorSummaryPdfScreen> createState() =>
      _DoctorSummaryPdfScreenState();
}

class _DoctorSummaryPdfScreenState
    extends State<DoctorSummaryPdfScreen> {
  bool _saving = false;
  final ReportService _reportService = ReportService();

  Future<Uint8List> _createPdf() async {
    final document = pw.Document();

    pw.MemoryImage? photo;
    if (widget.imagePath != null) {
      final file = File(widget.imagePath!);
      if (await file.exists()) {
        photo = pw.MemoryImage(await file.readAsBytes());
      }
    }

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(38),
        build: (context) => [
          pw.Text(
            'MEDVAULT AI',
            style: pw.TextStyle(
              fontSize: 23,
              fontWeight: pw.FontWeight.bold,
              color: PdfColor.fromHex('#10988B'),
            ),
          ),
          pw.SizedBox(height: 5),
          pw.Text(
            'DOCTOR SUMMARY',
            style: pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.Divider(),
          pw.Text(
            'Generated: ${DateTime.now().toLocal()}',
            style: const pw.TextStyle(fontSize: 9),
          ),
          pw.SizedBox(height: 18),
          if (photo != null) ...[
            pw.Text(
              'Uploaded photograph',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 8),
            pw.Center(
              child: pw.Image(photo, height: 180, fit: pw.BoxFit.contain),
            ),
            pw.SizedBox(height: 16),
          ],
          pw.Text(
            widget.summary,
            style: const pw.TextStyle(fontSize: 11, lineSpacing: 4),
          ),
          pw.SizedBox(height: 25),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            color: PdfColor.fromHex('#FFF5E5'),
            child: pw.Text(
              'This document records user-provided information. '
              'It is not a medical diagnosis or treatment recommendation. '
              'Please consult a qualified healthcare professional.',
              style: const pw.TextStyle(fontSize: 9),
            ),
          ),
        ],
      ),
    );

    return document.save();
  }

  Future<void> _savePdf() async {
    if (_saving) return;

    setState(() => _saving = true);

    try {
      final bytes = await _createPdf();

      final id = await _reportService.saveGeneratedReport(
        bytes,
        fileName: 'Care_Assist_Summary_${DateTime.now().millisecondsSinceEpoch}.pdf',
        category: 'Care Assist',
        description: 'Generated Doctor Summary',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('PDF saved to Medical Vault. Report ID: $id'),
          backgroundColor: AppColors.dark,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save PDF: $error')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _copyText() async {
    await Clipboard.setData(ClipboardData(text: widget.summary));
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Summary copied.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Doctor Summary PDF'),
        backgroundColor: AppColors.pale,
        foregroundColor: AppColors.dark,
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.picture_as_pdf, color: Colors.red, size: 30),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'PDF Preview',
                        style: TextStyle(
                          color: AppColors.dark,
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                        ),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 25),
                if (widget.imagePath != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      File(widget.imagePath!),
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.contain,
                    ),
                  ),
                const SizedBox(height: 12),
                SelectableText(
                  widget.summary,
                  style: const TextStyle(
                    color: AppColors.dark,
                    height: 1.6,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 54,
            child: FilledButton.icon(
              onPressed: _saving ? null : _savePdf,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.cloud_upload_outlined),
              label: Text(
                _saving ? 'Saving PDF...' : 'Save PDF to Medical Vault',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.teal,
                foregroundColor: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _copyText,
            icon: const Icon(Icons.copy),
            label: const Text('Copy Summary Text'),
          ),
          const SizedBox(height: 12),
          const Text(
            'The saved PDF will be listed in your Medical Reports. '
            'Cloud storage depends on a successful Firebase upload.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
