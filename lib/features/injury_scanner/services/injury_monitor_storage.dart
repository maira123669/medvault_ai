import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class InjuryMonitorStorage {
  InjuryMonitorStorage._();

  static final InjuryMonitorStorage instance = InjuryMonitorStorage._();

  static const FlutterSecureStorage _secureStorage =
      FlutterSecureStorage();

  static const String _keyPrefix = 'medvault_injury_key_';
  static final AesGcm _algorithm = AesGcm.with256bits();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;

    final dbPath = await getDatabasesPath();

    _database = await openDatabase(
      join(dbPath, 'medvault_injury_monitor.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE injury_sessions (
            uid TEXT NOT NULL,
            session_id TEXT NOT NULL,
            nonce TEXT NOT NULL,
            cipher_text TEXT NOT NULL,
            mac TEXT NOT NULL,
            PRIMARY KEY (uid, session_id)
          )
        ''');
      },
    );

    return _database!;
  }

  String _keyName(String uid) {
    final encoded = base64Url.encode(utf8.encode(uid));
    return '$_keyPrefix${encoded.replaceAll('=', '')}';
  }

  Future<SecretKey> _getEncryptionKey(String uid) async {
    if (uid.trim().isEmpty) {
      throw ArgumentError('Account UID cannot be empty.');
    }

    final savedKey = await _secureStorage.read(key: _keyName(uid));

    if (savedKey != null) {
      return SecretKey(base64Decode(savedKey));
    }

    final newKey = await _algorithm.newSecretKey();
    final bytes = await newKey.extractBytes();

    await _secureStorage.write(
      key: _keyName(uid),
      value: base64Encode(bytes),
    );

    return SecretKey(bytes);
  }

  Future<Map<String, dynamic>> saveSession({
    required String uid,
    String? imagePath,
    required String concern,
    required String notes,
  }) async {
    final sessionId =
        '${DateTime.now().microsecondsSinceEpoch}_${Random.secure().nextInt(999999)}';

    String? permanentImagePath;

    if (imagePath != null && imagePath.trim().isNotEmpty) {
      final source = File(imagePath);

      if (!await source.exists()) {
        throw Exception('The selected image could not be found.');
      }

      final appDirectory = await getApplicationDocumentsDirectory();
      final encodedUid =
          base64Url.encode(utf8.encode(uid)).replaceAll('=', '');
      final injuryDirectory = Directory(
        join(appDirectory.path, 'medvault_injury_scans', encodedUid),
      );

      await injuryDirectory.create(recursive: true);

      final fileExtension = extension(imagePath).isEmpty
          ? '.jpg'
          : extension(imagePath);

      final destination = join(
        injuryDirectory.path,
        '$sessionId$fileExtension',
      );

      await source.copy(destination);
      permanentImagePath = destination;
    }

    final session = <String, dynamic>{
      'sessionId': sessionId,
      'createdAt': DateTime.now().toIso8601String(),
      'concern': concern,
      'notes': notes.trim(),
      'imagePath': permanentImagePath,
    };

    try {
      final key = await _getEncryptionKey(uid);
      final encrypted = await _algorithm.encrypt(
        utf8.encode(jsonEncode(session)),
        secretKey: key,
      );

      final db = await database;

      await db.insert(
        'injury_sessions',
        {
          'uid': uid,
          'session_id': sessionId,
          'nonce': base64Encode(encrypted.nonce),
          'cipher_text': base64Encode(encrypted.cipherText),
          'mac': base64Encode(encrypted.mac.bytes),
        },
        conflictAlgorithm: ConflictAlgorithm.abort,
      );

      return session;
    } catch (_) {
      if (permanentImagePath != null) {
        final savedFile = File(permanentImagePath);
        if (await savedFile.exists()) {
          await savedFile.delete();
        }
      }
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getSessions(String uid) async {
    final db = await database;
    final key = await _getEncryptionKey(uid);

    final rows = await db.query(
      'injury_sessions',
      where: 'uid = ?',
      whereArgs: [uid],
    );

    final sessions = <Map<String, dynamic>>[];

    for (final row in rows) {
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
        sessions.add(decoded);
      }
    }

    sessions.sort((a, b) {
      final dateA = DateTime.tryParse(a['createdAt']?.toString() ?? '');
      final dateB = DateTime.tryParse(b['createdAt']?.toString() ?? '');

      return (dateB ?? DateTime(1970))
          .compareTo(dateA ?? DateTime(1970));
    });

    return sessions;
  }

  Future<void> deleteSession({
    required String uid,
    required String sessionId,
  }) async {
    final sessions = await getSessions(uid);
    final matches = sessions.where(
      (session) => session['sessionId'] == sessionId,
    );

    if (matches.isNotEmpty) {
      final imagePath = matches.first['imagePath']?.toString();

      if (imagePath != null && imagePath.isNotEmpty) {
        final imageFile = File(imagePath);
        if (await imageFile.exists()) {
          await imageFile.delete();
        }
      }
    }

    final db = await database;

    await db.delete(
      'injury_sessions',
      where: 'uid = ? AND session_id = ?',
      whereArgs: [uid, sessionId],
    );
  }
}
