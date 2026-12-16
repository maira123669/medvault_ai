import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class LocalReportStorage {
  LocalReportStorage._();

  static final LocalReportStorage instance = LocalReportStorage._();

  static const FlutterSecureStorage _secureStorage =
      FlutterSecureStorage();

  static const String _keyPrefix = 'medvault_report_key_';

  static final AesGcm _algorithm = AesGcm.with256bits();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;

    final dbPath = await getDatabasesPath();

    _database = await openDatabase(
      join(dbPath, 'medvault_local_reports.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE local_reports (
            uid TEXT NOT NULL,
            report_id TEXT NOT NULL,
            nonce TEXT NOT NULL,
            cipher_text TEXT NOT NULL,
            mac TEXT NOT NULL,
            PRIMARY KEY (uid, report_id)
          )
        ''');
      },
    );

    return _database!;
  }

  String _keyName(String uid) {
    final encodedUid = base64Url.encode(utf8.encode(uid));
    return '$_keyPrefix$encodedUid';
  }

  Future<SecretKey> _getEncryptionKey(String uid) async {
    if (uid.trim().isEmpty) {
      throw ArgumentError('Account UID cannot be empty.');
    }

    final keyName = _keyName(uid);
    final savedKey = await _secureStorage.read(key: keyName);

    if (savedKey != null) {
      return SecretKey(base64Decode(savedKey));
    }

    final newKey = await _algorithm.newSecretKey();
    final keyBytes = await newKey.extractBytes();

    await _secureStorage.write(
      key: keyName,
      value: base64Encode(keyBytes),
    );

    return SecretKey(keyBytes);
  }

  Future<void> saveReport({
    required String uid,
    required Map<String, dynamic> report,
  }) async {
    final reportId = report['reportId']?.toString();

    if (reportId == null || reportId.isEmpty) {
      throw ArgumentError('Report ID is required.');
    }

    final key = await _getEncryptionKey(uid);

    final secretBox = await _algorithm.encrypt(
      utf8.encode(jsonEncode(report)),
      secretKey: key,
    );

    final db = await database;

    await db.insert(
      'local_reports',
      {
        'uid': uid,
        'report_id': reportId,
        'nonce': base64Encode(secretBox.nonce),
        'cipher_text': base64Encode(secretBox.cipherText),
        'mac': base64Encode(secretBox.mac.bytes),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getReports(String uid) async {
    final db = await database;
    final key = await _getEncryptionKey(uid);

    final rows = await db.query(
      'local_reports',
      where: 'uid = ?',
      whereArgs: [uid],
    );

    final reports = <Map<String, dynamic>>[];

    for (final row in rows) {
      try {
        final secretBox = SecretBox(
          base64Decode(row['cipher_text'] as String),
          nonce: base64Decode(row['nonce'] as String),
          mac: Mac(base64Decode(row['mac'] as String)),
        );

        final clearText = await _algorithm.decrypt(
          secretBox,
          secretKey: key,
        );

        final decoded = jsonDecode(utf8.decode(clearText));

        if (decoded is Map<String, dynamic>) {
          reports.add(decoded);
        }
      } on SecretBoxAuthenticationError {
        throw Exception(
          'A local report could not be verified. '
          'Its encryption key or data may have changed.',
        );
      }
    }

    reports.sort((a, b) {
      final dateA = DateTime.tryParse(
        a['createdAt']?.toString() ?? '',
      );

      final dateB = DateTime.tryParse(
        b['createdAt']?.toString() ?? '',
      );

      return (dateB ?? DateTime(1970))
          .compareTo(dateA ?? DateTime(1970));
    });

    return reports;
  }

  Future<void> renameReport({
    required String uid,
    required String reportId,
    required String newName,
  }) async {
    final reports = await getReports(uid);

    final report = reports.where(
      (item) => item['reportId'] == reportId,
    );

    if (report.isEmpty) {
      throw Exception('Local report not found.');
    }

    final updated = Map<String, dynamic>.from(report.first);
    updated['fileName'] = newName;

    await saveReport(uid: uid, report: updated);
  }

  Future<void> deleteReport({
    required String uid,
    required String reportId,
  }) async {
    final db = await database;

    await db.delete(
      'local_reports',
      where: 'uid = ? AND report_id = ?',
      whereArgs: [uid, reportId],
    );
  }
}
