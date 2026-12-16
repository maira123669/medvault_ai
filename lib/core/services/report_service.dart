import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfx/pdfx.dart';
import 'package:uuid/uuid.dart';
import 'local_report_storage.dart';
import '../../features/reports/medical_values_service.dart';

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
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _imagePicker = ImagePicker();

  CollectionReference<Map<String, dynamic>> get _reports {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please log in first.');
    }

    return _firestore.collection('users').doc(user.uid).collection('reports');
  }

  // ---------------------------------------------------------
  // FILE HELPERS
  // ---------------------------------------------------------

  Future<Directory> _getReportDirectory(String uid) async {
    final appDirectory = await getApplicationDocumentsDirectory();

    final directory = Directory(
      '${appDirectory.path}/medvault_reports/$uid',
    );

    await directory.create(recursive: true);
    return directory;
  }

  String _safeFileName(String name) {
    final baseName = name.split(RegExp(r'[/\\]')).last;

    final safeName = baseName.replaceAll(
      RegExp(r'[^a-zA-Z0-9._-]'),
      '_',
    );

    return safeName.isEmpty ? 'report' : safeName;
  }

  Future<String> _getContentHash(File source) async {
    final digest = await sha256.bind(source.openRead()).first;
    return digest.toString();
  }
  Future<void> _saveLocalMetadata(
    String uid,
    Map<String, dynamic> data,
  ) async {
    final localData = Map<String, dynamic>.from(data);

    final createdAt = localData['createdAt'];
    if (createdAt is Timestamp) {
      localData['createdAt'] =
          createdAt.toDate().toIso8601String();
    }

    await LocalReportStorage.instance.saveReport(
      uid: uid,
      report: localData,
    );
  }

  Future<String?> _findDuplicateByHash(
    String uid,
    String contentHash,
  ) async {
    // Check encrypted local reports first.
    final localReports =
        await LocalReportStorage.instance.getReports(uid);

    for (final report in localReports) {
      if (report['contentHash'] == contentHash) {
        return report['fileName']?.toString() ?? 'Existing report';
      }
    }

    // Firestore duplicate check is best-effort.
    try {
      final result = await _reports
          .where('contentHash', isEqualTo: contentHash)
          .limit(1)
          .get();

      if (result.docs.isEmpty) return null;

      return result.docs.first.data()['fileName'] as String? ??
          'Existing report';
    } catch (error) {
      debugPrint('Firebase duplicate check skipped: $error');
      return null;
    }
  }

  // ---------------------------------------------------------
  // FILE RESOLUTION (SHARED BY OPEN & SHARE)
  // ---------------------------------------------------------

  Future<File?> resolveReportFile(
    Map<String, dynamic> data,
    String reportId,
  ) async {
    final fileName = (data['fileName'] ?? 'Medical report').toString();
    var localPath = (data['localPath'] ?? '').toString();

    File? file;

    // 1. Check supplied localPath
    if (localPath.isNotEmpty) {
      final localFile = File(localPath);
      if (await localFile.exists()) {
        file = localFile;
      }
    }

    // 2. Check LocalReportStorage by reportId using authenticated user UID
    if (file == null) {
      final user = _auth.currentUser;
      if (user != null) {
        try {
          final locals = await getLocalReports(user.uid);
          final match = locals.firstWhere(
            (item) =>
                (item['reportId'] ?? item['report_id'] ?? '').toString() ==
                reportId,
            orElse: () => {},
          );
          if (match.isNotEmpty) {
            final p = (match['localPath'] ?? '').toString();
            if (p.isNotEmpty && await File(p).exists()) {
              file = File(p);
              if (match['structuredData'] != null &&
                  data['structuredData'] == null) {
                data['structuredData'] = match['structuredData'];
              }
            }
          }
        } catch (e) {
          debugPrint('Local report resolution error: $e');
        }
      }
    }

    // 3. Fallback to storage directory check if localPath wasn't valid
    if (file == null) {
      final user = _auth.currentUser;
      if (user != null) {
        try {
          final dir = await _getReportDirectory(user.uid);
          final safeName = _safeFileName(fileName);
          final fallbackFile = File('${dir.path}/${reportId}_$safeName');
          if (await fallbackFile.exists()) {
            file = fallbackFile;
          }
        } catch (_) {}
      }
    }

    // 4. Cloud download fallback if downloadUrl exists
    if (file == null) {
      final downloadUrl = (data['downloadUrl'] ?? '').toString();
      if (downloadUrl.isNotEmpty) {
        try {
          final temporaryDirectory = await getTemporaryDirectory();
          final safeName = fileName.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
          final downloadedFile = File(
            '${temporaryDirectory.path}/${reportId}_$safeName',
          );
          await FirebaseStorage.instance
              .refFromURL(downloadUrl)
              .writeToFile(downloadedFile);
          if (await downloadedFile.exists()) {
            file = downloadedFile;
          }
        } catch (e) {
          debugPrint('Cloud download fallback error: $e');
        }
      }
    }

    return file;
  }

  // ---------------------------------------------------------
  // FILE PICKERS
  // ---------------------------------------------------------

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

  // ---------------------------------------------------------
  // DUPLICATE DETECTION
  // ---------------------------------------------------------

  Future<String?> findDuplicate(File source) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Please log in first.');
    }

    if (!await source.exists()) {
      throw Exception('Selected file could not be found.');
    }

    final contentHash = await _getContentHash(source);

    return _findDuplicateByHash(user.uid, contentHash);
  }

  // ---------------------------------------------------------
  // OCR
  // ---------------------------------------------------------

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

    return const OcrResult(
      text: '',
      status: 'unsupported',
    );
  }

  Future<OcrResult> _extractImageText(File file) async {
    final recognizer = TextRecognizer(
      script: TextRecognitionScript.latin,
    );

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
    final recognizer = TextRecognizer(
      script: TextRecognitionScript.latin,
    );

    PdfDocument? document;
    File? temporaryImage;

    var processedPages = 0;

    try {
      document = await PdfDocument.openFile(file.path);

      final totalPages = document.pagesCount;
      final pagesToProcess = totalPages > 10 ? 10 : totalPages;

      final tempDirectory = await getTemporaryDirectory();

      temporaryImage = File(
        '${tempDirectory.path}/medvault_ocr_${const Uuid().v4()}.png',
      );

      final extractedPages = <String>[];

      for (var pageNumber = 1;
      pageNumber <= pagesToProcess;
      pageNumber++) {
        final page = await document.getPage(pageNumber);

        try {
          final rendered = await page.render(
            width: page.width * 2,
            height: page.height * 2,
            format: PdfPageImageFormat.png,
          );

          if (rendered == null) continue;

          await temporaryImage.writeAsBytes(
            rendered.bytes,
            flush: true,
          );

          final inputImage = InputImage.fromFilePath(
            temporaryImage.path,
          );

          final result = await recognizer.processImage(inputImage);

          processedPages++;

          final pageText = _formatTextWithLayout(result).trim();

          if (pageText.isNotEmpty) {
            extractedPages.add(
              '--- Page $pageNumber ---\n$pageText',
            );
          }
        } finally {
          await page.close();
        }
      }

      final text = extractedPages.join('\n\n').trim();

      return OcrResult(
        text: text,
        status: text.isEmpty ? 'no_text' : 'success',
        pagesProcessed: processedPages,
      );
    } finally {
      if (temporaryImage != null && await temporaryImage.exists()) {
        await temporaryImage.delete();
      }

      await document?.close();
      await recognizer.close();
    }
  }

  // ---------------------------------------------------------
  // OCR TEXT LAYOUT
  // ---------------------------------------------------------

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

      for (var rowIndex = rows.length - 1;
      rowIndex >= 0;
      rowIndex--) {
        final row = rows[rowIndex];

        final rowTop = row
            .map((item) => item.top)
            .reduce((a, b) => a < b ? a : b);

        final rowBottom = row
            .map((item) => item.bottom)
            .reduce((a, b) => a > b ? a : b);

        final rowCenter = row
            .map((item) => item.centerY)
            .reduce((a, b) => a + b) /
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

      output.add(
        row.map((item) => item.text).join(' | '),
      );
    }

    return output.join('\n');
  }

  // ---------------------------------------------------------
  // SAVE OCR REPORT
  // ---------------------------------------------------------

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

    final duplicateName = await _findDuplicateByHash(user.uid, contentHash);

    if (duplicateName != null) {
      throw DuplicateReportException(duplicateName);
    }

    final directory = await _getReportDirectory(user.uid);

    final id = const Uuid().v4();

    final extension = originalName.contains('.')
        ? originalName.split('.').last.toLowerCase()
        : 'unknown';

    final safeName = _safeFileName(originalName);

    final destination = File('${directory.path}/${id}_$safeName');

    await source.copy(destination.path);

    final safeExtractedText = extractedText.length > 40000
        ? extractedText.substring(0, 40000)
        : extractedText;

    final fileSize = await destination.length();

    final structuredParams = MedicalValuesService.extractStructuredParameters(
      text: safeExtractedText,
    );

    final structuredData = structuredParams.isNotEmpty
        ? {
            'structuredVersion': '1.0',
            'extractedAt': DateTime.now().toIso8601String(),
            'parameters': structuredParams.map((p) => p.toJson()).toList(),
          }
        : null;

    final reportData = <String, dynamic>{
      'reportId': id,
      'fileName': originalName,
      'fileType': extension,
      'category': category,
      'description': description,
      'localPath': destination.path,
      'downloadUrl': '',
      'fileSize': fileSize,
      'extractedText': safeExtractedText,
      'ocrStatus': ocrStatus,
      'ocrEngine': 'Google ML Kit - Latin',
      'contentHash': contentHash,
      'createdAt': Timestamp.now(),
      'storageType': 'local',
      'status': 'saved',
      if (structuredData != null) 'structuredData': structuredData,
    };

    await _saveLocalMetadata(user.uid, reportData);

    try {
      await _reports.doc(id).set(reportData);
    } catch (error) {
      debugPrint('Firebase report sync pending: $error');
    }

    return id;
  }

  // ---------------------------------------------------------
  // GENERAL FILE PICKER AND SAVE
  // ---------------------------------------------------------

  Future<String?> pickAndSaveReport({
    String category = 'General',
    String description = '',
  }) async {
    final selected = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg'],
    );

    if (selected == null || selected.path == null) {
      return null;
    }

    final source = File(selected.path!);

    return _saveFile(
      source,
      selected.name,
      selected.extension ?? 'unknown',
      await source.length(),
      category: category,
      description: description,
    );
  }

  Future<String?> pickAndSaveImage(
      ImageSource source, {
        String category = 'General',
        String description = '',
      }) async {
    final image = await _imagePicker.pickImage(source: source);

    if (image == null) return null;

    final file = File(image.path);

    final extension = image.name.contains('.')
        ? image.name.split('.').last
        : 'jpg';

    return _saveFile(
      file,
      image.name,
      extension,
      await file.length(),
      category: category,
      description: description,
    );
  }

  Future<String> _saveFile(
      File source,
      String originalName,
      String extension,
      int size, {
        String category = 'General',
        String description = '',
      }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please log in first.');
    }

    if (!await source.exists()) {
      throw Exception('Selected file could not be found.');
    }

    final contentHash = await _getContentHash(source);

    final duplicateName = await _findDuplicateByHash(user.uid, contentHash);

    if (duplicateName != null) {
      throw DuplicateReportException(duplicateName);
    }

    final directory = await _getReportDirectory(user.uid);

    final id = const Uuid().v4();
    final safeName = _safeFileName(originalName);

    final destination = File('${directory.path}/${id}_$safeName');

    await source.copy(destination.path);

        final reportData = <String, dynamic>{

        'reportId': id,
        'fileName': originalName,
        'fileType': extension.toLowerCase(),
        'localPath': destination.path,
        'downloadUrl': '',
        'fileSize': size,
        'category': category,
        'description': description,
        'createdAt': Timestamp.now(),
        'contentHash': contentHash,
        'storageType': 'local',
        'status': 'saved',
    };

    await _saveLocalMetadata(user.uid, reportData);

    try {
      await _reports.doc(id).set(reportData);

      return id;
    } catch (error) {
      debugPrint('Firebase report sync pending: $error');
      return id;
    }
  }

  // ---------------------------------------------------------
  // SAVE GENERATED PDF
  // ---------------------------------------------------------

  Future<String> saveGeneratedReport(
      List<int> bytes, {
        required String fileName,
        String category = 'General',
        String description = '',
      }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please log in first.');
    }

    final directory = await _getReportDirectory(user.uid);

    final id = const Uuid().v4();
    final safeName = _safeFileName(fileName);

    final destination = File('${directory.path}/${id}_$safeName');

    await destination.writeAsBytes(bytes, flush: true);

        final reportData = <String, dynamic>{

        'reportId': id,
        'fileName': fileName,
        'fileType': 'pdf',
        'localPath': destination.path,
        'downloadUrl': '',
        'fileSize': bytes.length,
        'category': category,
        'description': description,
        'createdAt': Timestamp.now(),
        'storageType': 'local',
        'status': 'saved',
    };

    await _saveLocalMetadata(user.uid, reportData);

    try {
      await _reports.doc(id).set(reportData);

      return id;
    } catch (error) {
      debugPrint('Firebase report sync pending: $error');
      return id;
    }
  }

  // ---------------------------------------------------------
  // RENAME REPORT
  // ---------------------------------------------------------

  Future<void> renameReport(
      String reportId,
      String newName,
      ) async {
    final trimmedName = newName.trim();

    if (trimmedName.isEmpty) {
      throw Exception('Report name cannot be empty.');
    }

    if (RegExp(r'[<>:"/\\|?*]').hasMatch(trimmedName)) {
      throw Exception('Report name contains invalid characters.');
    }

    await _reports.doc(reportId).update({
      'fileName': trimmedName,
      'renamedAt': FieldValue.serverTimestamp(),
    });
  }

  // ---------------------------------------------------------
  // GET REPORTS
  // ---------------------------------------------------------

  Future<List<Map<String, dynamic>>> getLocalReports(String uid) {
    return LocalReportStorage.instance.getReports(uid);
  }
  Stream<QuerySnapshot<Map<String, dynamic>>> getReports() {
    return _reports.orderBy(
      'createdAt',
      descending: true,
    ).snapshots();
  }

  // ---------------------------------------------------------
  // DELETE REPORT
  // ---------------------------------------------------------

  Future<void> deleteReport(
    String uid,
    String reportId,
    String localPath, {
    String? downloadUrl,
  }) async {
    // 1. Delete encrypted SQLite metadata first
    if (uid.isNotEmpty) {
      try {
        await LocalReportStorage.instance.deleteReport(
          uid: uid,
          reportId: reportId,
        );
      } catch (error) {
        debugPrint('Local SQLite metadata deletion error: $error');
      }
    }

    // 2. Delete local file copy if exists
    if (localPath.isNotEmpty) {
      try {
        final file = File(localPath);
        if (await file.exists()) {
          await file.delete();
        }
      } catch (error) {
        debugPrint('Local file deletion error: $error');
      }
    }

    // 3. Delete cloud file if downloadUrl exists (best effort, unblock offline deletion)
    if (downloadUrl != null && downloadUrl.isNotEmpty) {
      try {
        await _storage.refFromURL(downloadUrl).delete();
      } catch (error) {
        debugPrint('Cloud storage deletion skipped/offline: $error');
      }
    }

    // 4. Delete Firestore metadata (best effort, unblock offline deletion)
    try {
      await _reports.doc(reportId).delete();
    } catch (error) {
      debugPrint('Firestore metadata deletion skipped/offline: $error');
    }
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
