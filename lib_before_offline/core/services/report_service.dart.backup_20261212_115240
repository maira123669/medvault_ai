import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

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

    final size = selected.lengthSync() ?? await selected.length() ?? 0;

    return _saveFile(
      File(selected.path!),
      selected.name,
      selected.extension ?? 'unknown',
      size,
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
    final size = await file.length();
    final extension = image.name.split('.').last;

    return _saveFile(
      file,
      image.name,
      extension,
      size,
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

    final appDirectory = await getApplicationDocumentsDirectory();
    final directory = Directory(
      '${appDirectory.path}/medvault_reports/${user.uid}',
    );

    await directory.create(recursive: true);

    final id = const Uuid().v4();
    final safeName = originalName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final destination = File('${directory.path}/${id}_$safeName');

    await source.copy(destination.path);

    String? downloadUrl;

    // Upload to Firebase Storage for cloud backup (best effort)
    try {
      final storageRef = _storage.ref().child(
        'users/${user.uid}/reports/${id}_$safeName',
      );
      final uploadTask = await storageRef.putFile(destination);
      downloadUrl = await uploadTask.ref.getDownloadURL();
    } catch (e) {
      debugPrint(
        'Firebase Storage upload failed (continuing with local copy): $e',
      );
    }

    try {
      await _reports.doc(id).set({
        'reportId': id,
        'fileName': originalName,
        'fileType': extension.toLowerCase(),
        'localPath': destination.path,
        'downloadUrl': downloadUrl ?? '',
        'fileSize': size,
        'category': category,
        'description': description,
        'createdAt': FieldValue.serverTimestamp(),
        'storageType': downloadUrl != null ? 'cloud' : 'local',
        'status': 'saved',
      });

      return id;
    } catch (e) {
      if (await destination.exists()) {
        await destination.delete();
      }
      rethrow;
    }
  }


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

    final appDirectory = await getApplicationDocumentsDirectory();
    final directory = Directory(
      '${appDirectory.path}/medvault_reports/${user.uid}',
    );
    await directory.create(recursive: true);

    final id = const Uuid().v4();
    final destination = File('${directory.path}/${id}_$fileName');
    await destination.writeAsBytes(bytes, flush: true);

    try {
      String? downloadUrl;
      try {
        final storageRef = _storage.ref().child(
          'users/${user.uid}/reports/${id}_$fileName',
        );
        final uploadTask = await storageRef.putFile(destination);
        downloadUrl = await uploadTask.ref.getDownloadURL();
      } catch (e) {
        debugPrint('PDF cloud upload failed: $e');
      }

      await _reports.doc(id).set({
        'reportId': id,
        'fileName': fileName,
        'fileType': 'pdf',
        'localPath': destination.path,
        'downloadUrl': downloadUrl ?? '',
        'fileSize': bytes.length,
        'category': category,
        'description': description,
        'createdAt': FieldValue.serverTimestamp(),
        'storageType': downloadUrl != null ? 'cloud' : 'local',
        'status': 'saved',
      });

      return id;
    } catch (e) {
      if (await destination.exists()) {
        await destination.delete();
      }
      rethrow;
    }
  }
  Future<void> renameReport(String reportId, String newName) async {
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

  Stream<QuerySnapshot<Map<String, dynamic>>> getReports() {
    return _reports.orderBy('createdAt', descending: true).snapshots();
  }

  Future<void> deleteReport(
    String reportId,
    String localPath, {
    String? downloadUrl,
  }) async {
    final user = _auth.currentUser;

    // 1. Delete local file
    final file = File(localPath);
    if (await file.exists()) {
      await file.delete();
    }

    // 2. Delete cloud file if user is logged in
    if (user != null) {
      try {
        final listResult = await _storage
            .ref()
            .child('users/${user.uid}/reports')
            .listAll();
        for (final item in listResult.items) {
          if (item.name.startsWith(reportId)) {
            await item.delete();
            break;
          }
        }
      } catch (e) {
        debugPrint('Cloud storage deletion error: $e');
      }
    }

    // 3. Delete Firestore entry
    await _reports.doc(reportId).delete();
  }
}

