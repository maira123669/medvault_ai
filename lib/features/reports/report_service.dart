import 'package:crypto/crypto.dart';

import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfx/pdfx.dart';
import 'package:uuid/uuid.dart';

class OcrResult {
  final String text;
  final String status;
  final int pagesProcessed;

  const OcrResult({
    required this.text,
    required this.status,
    this.pagesProcessed = 0,
  });
}

class DuplicateReportException implements Exception {
  final String existingFileName;

  const DuplicateReportException(this.existingFileName);

  @override
  String toString() => 'This report already exists: $existingFileName';
}

class ReportService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final ImagePicker _imagePicker = ImagePicker();

  CollectionReference<Map<String, dynamic>> get _reports {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please log in first.');
    }

    return _firestore.collection('users').doc(user.uid).collection('reports');
  }

  Future<String> _getContentHash(File source) async {
    final digest = await sha256.bind(source.openRead()).first;
    return digest.toString();
  }

  Future<String?> findDuplicate(File source) async {
    if (!await source.exists()) {
      throw Exception('Selected file could not be found.');
    }

    final contentHash = await _getContentHash(source);
    print('DUPLICATE CHECK HASH: $contentHash');
    print('DUPLICATE CHECK USER: ${_auth.currentUser?.uid}');

    final result = await _reports
        .where('contentHash', isEqualTo: contentHash)
        .limit(1)
        .get();

    print('DUPLICATE QUERY MATCHES: ${result.docs.length}');
    if (result.docs.isEmpty) return null;

    return result.docs.first.data()['fileName'] as String? ?? 'Existing report';
  }

  Future<File?> pickReportFile() async {
    final selected = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg'],
    );

    if (selected == null) return null;

    final path = selected.path;
    if (path == null) {
      throw Exception('The selected file could not be accessed.');
    }

    return File(path);
  }

  Future<File?> pickImageFile(ImageSource source) async {
    final image = await _imagePicker.pickImage(source: source);
    if (image == null) return null;
    return File(image.path);
  }

  Future<OcrResult> extractText(File file) async {
    if (!await file.exists()) {
      throw Exception('Selected file could not be found.');
    }

    final extension = file.path.split('.').last.toLowerCase();

    if (extension == 'pdf') {
      return _extractPdfText(file);
    }

    if (['png', 'jpg', 'jpeg'].contains(extension)) {
      return _extractImageText(file);
    }

    return const OcrResult(text: '', status: 'unsupported');
  }

  Future<OcrResult> _extractImageText(File file) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);

    try {
      final inputImage = InputImage.fromFilePath(file.path);
      final result = await recognizer.processImage(inputImage);
      final text = _formatTextWithLayout(result).trim();

      return OcrResult(
        text: text,
        status: text.isEmpty ? 'no_text' : 'success',
        pagesProcessed: 1,
      );
    } finally {
      await recognizer.close();
    }
  }

  Future<OcrResult> _extractPdfText(File file) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);

    PdfDocument? document;
    File? temporaryImage;

    try {
      document = await PdfDocument.openFile(file.path);

      final totalPages = document.pagesCount;
      final pagesToProcess = totalPages > 10 ? 10 : totalPages;

      final tempDirectory = await getTemporaryDirectory();
      temporaryImage = File('${tempDirectory.path}/medvault_ocr_page.png');

      final extractedPages = <String>[];

      for (var pageNumber = 1; pageNumber <= pagesToProcess; pageNumber++) {
        final page = await document.getPage(pageNumber);

        try {
          final rendered = await page.render(
            width: page.width * 2,
            height: page.height * 2,
            format: PdfPageImageFormat.png,
          );

          if (rendered == null) {
            continue;
          }

          await temporaryImage.writeAsBytes(rendered.bytes, flush: true);

          final inputImage = InputImage.fromFilePath(temporaryImage.path);

          final result = await recognizer.processImage(inputImage);
          final pageText = _formatTextWithLayout(result).trim();

          if (pageText.isNotEmpty) {
            extractedPages.add('--- Page $pageNumber ---\n$pageText');
          }
        } finally {
          await page.close();
        }
      }

      final text = extractedPages.join('\n\n').trim();

      return OcrResult(
        text: text,
        status: text.isEmpty ? 'no_text' : 'success',
        pagesProcessed: pagesToProcess,
      );
    } finally {
      if (temporaryImage != null && await temporaryImage.exists()) {
        await temporaryImage.delete();
      }

      await document?.close();
      await recognizer.close();
    }
  }

  // Reconstruct OCR text using the actual visual positions of lines.
  // Lines on the same visual row are separated with " | ".
  String _formatTextWithLayout(RecognizedText recognizedText) {
    final positionedLines = <_PositionedOcrLine>[];

    for (final block in recognizedText.blocks) {
      for (final line in block.lines) {
        final value = line.text.trim();

        if (value.isEmpty) continue;

        final box = line.boundingBox;

        positionedLines.add(
          _PositionedOcrLine(
            text: value,
            left: box.left,
            top: box.top,
            right: box.right,
            bottom: box.bottom,
          ),
        );
      }
    }

    if (positionedLines.isEmpty) {
      return recognizedText.text.trim();
    }

    positionedLines.sort((a, b) {
      final verticalOrder = a.top.compareTo(b.top);
      if (verticalOrder != 0) return verticalOrder;
      return a.left.compareTo(b.left);
    });

    final rows = <List<_PositionedOcrLine>>[];

    for (final line in positionedLines) {
      var matchingRow = -1;

      // Search recent visual rows for a line at approximately the same height.
      for (var rowIndex = rows.length - 1; rowIndex >= 0; rowIndex--) {
        final row = rows[rowIndex];

        final rowTop = row
            .map((item) => item.top)
            .reduce((a, b) => a < b ? a : b);

        final rowBottom = row
            .map((item) => item.bottom)
            .reduce((a, b) => a > b ? a : b);

        final rowCenter =
            row.map((item) => item.centerY).reduce((a, b) => a + b) /
            row.length;

        final rowMinHeight = row
            .map((item) => item.height)
            .reduce((a, b) => a < b ? a : b);

        final overlap =
            (line.bottom < rowBottom ? line.bottom : rowBottom) -
            (line.top > rowTop ? line.top : rowTop);

        final centerDifference = (line.centerY - rowCenter).abs();

        final sameVisualRow =
            overlap >= rowMinHeight * 0.30 ||
            centerDifference <= rowMinHeight * 0.45;

        if (sameVisualRow) {
          matchingRow = rowIndex;
          break;
        }

        // Lines are sorted from top to bottom.
        if (line.top > rowBottom + line.height) {
          break;
        }
      }

      if (matchingRow == -1) {
        rows.add([line]);
      } else {
        rows[matchingRow].add(line);
      }
    }

    final output = <String>[];

    for (final row in rows) {
      row.sort((a, b) => a.left.compareTo(b.left));

      output.add(row.map((item) => item.text).join(' | '));
    }

    return output.join('\n');
  }

  Future<String> saveReport({
    required File source,
    required String originalName,
    required String category,
    required String description,
    required String extractedText,
    required String ocrStatus,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please log in first.');
    }

    if (!await source.exists()) {
      throw Exception('Selected file could not be found.');
    }

    final contentHash = await _getContentHash(source);

    final duplicate = await _reports
        .where('contentHash', isEqualTo: contentHash)
        .limit(1)
        .get();

    if (duplicate.docs.isNotEmpty) {
      final existingName =
          duplicate.docs.first.data()['fileName'] as String? ??
          'Existing report';

      throw DuplicateReportException(existingName);
    }

    final appDirectory = await getApplicationDocumentsDirectory();
    final directory = Directory(
      '${appDirectory.path}/medvault_reports/${user.uid}',
    );

    await directory.create(recursive: true);

    final id = const Uuid().v4();
    final extension = originalName.contains('.')
        ? originalName.split('.').last.toLowerCase()
        : 'unknown';

    final safeName = originalName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');

    final destination = File('${directory.path}/${id}_$safeName');
    await source.copy(destination.path);

    final safeExtractedText = extractedText.length > 40000
        ? extractedText.substring(0, 40000)
        : extractedText;

    final fileSize = await destination.length();

    try {
      await _reports.doc(id).set({
        'reportId': id,
        'fileName': originalName,
        'fileType': extension,
        'category': category,
        'description': description,
        'localPath': destination.path,
        'fileSize': fileSize,
        'extractedText': safeExtractedText,
        'ocrStatus': ocrStatus,
        'ocrEngine': 'Google ML Kit - Latin',
        'contentHash': contentHash,
        'createdAt': Timestamp.now(),
        'storageType': 'local',
        'status': 'saved',
      });
    } catch (error) {
      try {
        if (await destination.exists()) {
          await destination.delete();
        }
      } catch (_) {
        // Preserve the original Firestore error.
      }

      rethrow;
    }

    return id;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getReports() {
    return _reports.orderBy('createdAt', descending: true).snapshots();
  }

  Future<void> deleteReport(
    String reportId,
    String localPath, {
    String? downloadUrl,
  }) async {
    if (localPath.isNotEmpty) {
      final file = File(localPath);
      if (await file.exists()) {
        await file.delete();
      }
    }

    // Support deleting older reports that may already have a Storage URL.
    if (downloadUrl != null && downloadUrl.isNotEmpty) {
      try {
        await FirebaseStorage.instance.refFromURL(downloadUrl).delete();
      } catch (_) {
        // Continue deleting the Firestore record if the remote file
        // is already missing or cannot be reached.
      }
    }

    await _reports.doc(reportId).delete();
  }
}

class _PositionedOcrLine {
  final String text;
  final double left;
  final double top;
  final double right;
  final double bottom;

  const _PositionedOcrLine({
    required this.text,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  double get centerY => (top + bottom) / 2;

  double get height => bottom - top;
}
