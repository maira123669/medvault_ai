import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

class ReportService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final ImagePicker _imagePicker = ImagePicker();

  CollectionReference<Map<String, dynamic>> get _reports {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please log in first.');
    }

    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('reports');
  }

  Future<String?> pickAndSaveReport() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg'],
    );

    if (result == null || result.files.single.path == null) {
      return null;
    }

    final selected = result.files.single;

    return _saveFile(
      File(selected.path!),
      selected.name,
      selected.extension ?? 'unknown',
      selected.size,
    );
  }

  Future<String?> pickAndSaveImage(ImageSource source) async {
    final image = await _imagePicker.pickImage(source: source);

    if (image == null) return null;

    final file = File(image.path);
    final size = await file.length();
    final extension = image.name.split('.').last;

    return _saveFile(file, image.name, extension, size);
  }

  Future<String> _saveFile(
      File source,
      String originalName,
      String extension,
      int size,
      ) async {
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
    final safeName = originalName.replaceAll(
      RegExp(r'[^a-zA-Z0-9._-]'),
      '_',
    );

    final destination = File(
      '${directory.path}/${id}_$safeName',
    );

    await source.copy(destination.path);

    try {
      await _reports.doc(id).set({
        'reportId': id,
        'fileName': originalName,
        'fileType': extension.toLowerCase(),
        'localPath': destination.path,
        'fileSize': size,
        'createdAt': FieldValue.serverTimestamp(),
        'storageType': 'local',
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

  Stream<QuerySnapshot<Map<String, dynamic>>> getReports() {
    return _reports
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<void> deleteReport(
      String reportId,
      String localPath,
      ) async {
    final file = File(localPath);

    if (await file.exists()) {
      await file.delete();
    }

    await _reports.doc(reportId).delete();
  }
}
