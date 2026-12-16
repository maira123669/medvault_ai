import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class OfflinePinService {
  OfflinePinService._();

  static final OfflinePinService instance = OfflinePinService._();

  static const FlutterSecureStorage _storage =
      FlutterSecureStorage();

  static const String _uidKey = 'offline_account_uid';
  static const String _emailKey = 'offline_account_email';
  static const String _nameKey = 'offline_account_name';
  static const String _saltKey = 'offline_pin_salt';
  static const String _hashKey = 'offline_pin_hash';
  static const String _attemptsKey = 'offline_pin_attempts';
  static const String _lockUntilKey = 'offline_pin_lock_until';

  static const int _maxAttempts = 5;
  static const int _lockDurationSeconds = 60;

  static final Pbkdf2 _pbkdf2 = Pbkdf2.hmacSha256(
    iterations: 200000,
    bits: 256,
  );

  Future<void> saveAccount({
    required String uid,
    required String email,
    required String displayName,
  }) async {
    final cleanUid = uid.trim();

    if (cleanUid.isEmpty) {
      throw ArgumentError('Account UID cannot be empty.');
    }

    final previousUid = await _storage.read(key: _uidKey);

    if (previousUid != null && previousUid != cleanUid) {
      await _storage.delete(key: _saltKey);
      await _storage.delete(key: _hashKey);
      await _storage.delete(key: _attemptsKey);
      await _storage.delete(key: _lockUntilKey);
    }

    await _storage.write(key: _uidKey, value: cleanUid);
    await _storage.write(key: _emailKey, value: email);
    await _storage.write(key: _nameKey, value: displayName);
  }

  Future<Map<String, String>?> getSavedAccount() async {
    final uid = await _storage.read(key: _uidKey);

    if (uid == null || uid.trim().isEmpty) {
      return null;
    }

    return {
      'uid': uid,
      'email': await _storage.read(key: _emailKey) ?? '',
      'displayName': await _storage.read(key: _nameKey) ?? 'User',
    };
  }

  Future<bool> hasConfiguredPin() async {
    final salt = await _storage.read(key: _saltKey);
    final hash = await _storage.read(key: _hashKey);
    final account = await getSavedAccount();

    return salt != null && hash != null && account != null;
  }

  Future<void> setupPin(String pin) async {
    if (!RegExp(r'^\d{6}$').hasMatch(pin)) {
      throw ArgumentError('PIN must contain exactly six digits.');
    }

    final account = await getSavedAccount();

    if (account == null) {
      throw StateError('No saved account is available.');
    }

    final salt = await SecretKeyData.random(length: 16).extractBytes();

    final derivedKey = await _pbkdf2.deriveKeyFromPassword(
      password: pin,
      nonce: salt,
    );

    final hash = await derivedKey.extractBytes();

    await _storage.write(
      key: _saltKey,
      value: base64Encode(salt),
    );

    await _storage.write(
      key: _hashKey,
      value: base64Encode(hash),
    );

    await _storage.write(key: _attemptsKey, value: '0');
    await _storage.delete(key: _lockUntilKey);
  }

  Future<bool> isLocked() async {
    final value = await _storage.read(key: _lockUntilKey);

    if (value == null) return false;

    final lockUntil = int.tryParse(value);

    if (lockUntil == null) {
      await _storage.delete(key: _lockUntilKey);
      return false;
    }

    final now = DateTime.now().millisecondsSinceEpoch;

    if (now >= lockUntil) {
      await _storage.delete(key: _lockUntilKey);
      await _storage.write(key: _attemptsKey, value: '0');
      return false;
    }

    return true;
  }

  Future<int> remainingLockSeconds() async {
    final value = await _storage.read(key: _lockUntilKey);

    if (value == null) return 0;

    final lockUntil = int.tryParse(value);

    if (lockUntil == null) return 0;

    final remaining =
        lockUntil - DateTime.now().millisecondsSinceEpoch;

    if (remaining <= 0) return 0;

    return (remaining / 1000).ceil();
  }

  Future<void> _recordFailedAttempt() async {
    final attemptsValue = await _storage.read(key: _attemptsKey);
    final attempts = (int.tryParse(attemptsValue ?? '0') ?? 0) + 1;

    if (attempts >= _maxAttempts) {
      final lockUntil = DateTime.now()
          .add(const Duration(seconds: _lockDurationSeconds))
          .millisecondsSinceEpoch;

      await _storage.write(
        key: _lockUntilKey,
        value: lockUntil.toString(),
      );

      await _storage.write(key: _attemptsKey, value: '0');
    } else {
      await _storage.write(
        key: _attemptsKey,
        value: attempts.toString(),
      );
    }
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;

    var difference = 0;

    for (var i = 0; i < a.length; i++) {
      difference |= a[i] ^ b[i];
    }

    return difference == 0;
  }
  Future<bool> verifyPin(String pin) async {
    if (!RegExp(r'^\d{6}$').hasMatch(pin)) {
      return false;
    }

    if (await isLocked()) {
      return false;
    }

    final savedSalt = await _storage.read(key: _saltKey);
    final savedHash = await _storage.read(key: _hashKey);

    if (savedSalt == null || savedHash == null) {
      return false;
    }

    try {
      final salt = base64Decode(savedSalt);
      final expectedHash = base64Decode(savedHash);

      final derivedKey = await _pbkdf2.deriveKeyFromPassword(
        password: pin,
        nonce: salt,
      );

      final actualHash = await derivedKey.extractBytes();

      final matches = actualHash.length == expectedHash.length &&
          _constantTimeEquals(actualHash, expectedHash);

      if (matches) {
        await _storage.write(key: _attemptsKey, value: '0');
        await _storage.delete(key: _lockUntilKey);
        return true;
      }

      await _recordFailedAttempt();
      return false;
    } catch (_) {
      return false;
    }
  }
}



