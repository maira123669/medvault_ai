import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants/app_colors.dart';

class EmergencyQrScreen extends StatefulWidget {
  const EmergencyQrScreen({super.key});

  @override
  State<EmergencyQrScreen> createState() => _EmergencyQrScreenState();
}

class _EmergencyQrScreenState extends State<EmergencyQrScreen> {
  static const Duration _validity = Duration(hours: 24);

  static const Map<String, String> _fields = {
    'name': 'Full Name',
    'bloodGroup': 'Blood Group',
    'allergies': 'Allergies',
    'conditions': 'Medical Conditions',
    'emergencyContact': 'Emergency Contact',
  };

  String? _qrToken;
  String? _qrUrl;
  DateTime? _expiresAt;

  bool _revoked = false;
  bool _busy = false;

  Timer? _expiryTimer;

  final Set<String> _selected = {};

  Map<String, String> _profile = {};

  @override
  void initState() {
    super.initState();
    _loadProfile().then((profile) {
      if (!mounted) return;
      setState(() => _profile = profile);
    }).catchError((error) {
      _message('Unable to load emergency profile.');
    });
  }

  String _generateToken() {
    final random = Random.secure();
    final bytes = List<int>.generate(
      32,
      (_) => random.nextInt(256),
    );
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  bool get _isExpired =>
      _expiresAt != null &&
      !DateTime.now().isBefore(_expiresAt!);

  bool get _isActive =>
      _qrToken != null && !_revoked && !_isExpired;

  String get _status {
    if (_qrToken == null) return 'Not Generated';
    if (_revoked) return 'Revoked';
    if (_isExpired) return 'Expired';
    return 'Active';
  }

  Color get _statusColor {
    if (_isActive) return AppColors.teal;
    if (_revoked || _isExpired) return AppColors.red;
    return AppColors.muted;
  }

  String get _remainingTime {
    if (!_isActive || _expiresAt == null) return '00:00:00';

    final remaining = _expiresAt!.difference(DateTime.now());

    final hours = remaining.inHours.toString().padLeft(2, '0');
    final minutes = remaining.inMinutes.remainder(60)
        .toString().padLeft(2, '0');
    final seconds = remaining.inSeconds.remainder(60)
        .toString().padLeft(2, '0');

    return '$hours:$minutes:$seconds';
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<Map<String, String>> _loadProfile() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please log in first.');
    }

    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    if (!snapshot.exists) {
      throw Exception('Your profile was not found.');
    }

    final root = snapshot.data() ?? <String, dynamic>{};
    final nested = root['profile'];

    final profile = nested is Map
        ? Map<String, dynamic>.from(nested)
        : root;

    final result = <String, String>{};

    for (final key in _fields.keys) {
      final value = profile[key];

      if (value != null && value.toString().trim().isNotEmpty) {
        result[key] = value.toString().trim();
      }
    }

    return result;
  }

  Future<void> _generateQr() async {
    if (_busy) return;

    if (_selected.isEmpty) {
      _message('Please select at least one emergency detail.');
      return;
    }

    setState(() => _busy = true);

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Please log in first.');
      }

      final profile = await _loadProfile();

      final details = <String, String>{};

      for (final key in _fields.keys) {
        if (_selected.contains(key) && profile.containsKey(key)) {
          details[key] = profile[key]!;
        }
      }

      if (details.isEmpty) {
        throw Exception('Selected information is not available.');
      }

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Confirm Emergency QR'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'The following information will be accessible '
                  'to anyone who has this QR link:',
                ),
                const SizedBox(height: 14),
                ...details.entries.map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _fields[entry.key]!,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(entry.value),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Access expires after 24 hours. You can revoke '
                  'future access from this screen. Recipients may '
                  'save or copy information they have already viewed.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF8A672F),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Confirm & Generate'),
            ),
          ],
        ),
      );

      if (confirmed != true || !mounted) return;

      final collection = FirebaseFirestore.instance
          .collection('emergencyShares');

      // Revoke the previous active link before creating another.
      if (_isActive && _qrToken != null) {
        await collection.doc(_qrToken).update({
          'revoked': true,
        });
      }

      final token = _generateToken();
      final expiry = DateTime.now().toUtc().add(_validity);

      final url = Uri.https(
        'medvault-ai-dc074.web.app',
        '/emergency.html',
        {'token': token},
      ).toString();

      await collection.doc(token).set({
        'ownerUid': user.uid,
        'details': details,
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(expiry),
        'revoked': false,
      });

      if (!mounted) return;

      _expiryTimer?.cancel();

      setState(() {
        _profile = profile;
        _qrToken = token;
        _qrUrl = url;
        _expiresAt = expiry;
        _revoked = false;
      });

      _startTimer();
      _message('Emergency QR link generated successfully.');
    } catch (e) {
      _message('Unable to generate QR. Check your login and Firebase rules.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  void _startTimer() {
    _expiryTimer?.cancel();

    _expiryTimer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }

        if (_isExpired) {
          timer.cancel();
        }

        setState(() {});
      },
    );
  }

  Future<void> _revokeQr() async {
    if (!_isActive || _qrToken == null || _busy) return;

    setState(() => _busy = true);

    try {
      await FirebaseFirestore.instance
          .collection('emergencyShares')
          .doc(_qrToken)
          .update({'revoked': true});

      _expiryTimer?.cancel();

      if (!mounted) return;

      setState(() => _revoked = true);
      _message('Emergency QR access revoked.');
    } catch (e) {
      _message('Unable to revoke access. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clearQr() async {
    if (_busy) return;

    if (_isActive) {
      await _revokeQr();
      if (_isActive) return;
    }

    _expiryTimer?.cancel();

    setState(() {
      _qrToken = null;
      _qrUrl = null;
      _expiresAt = null;
      _revoked = false;
    });
  }


  Future<void> _copyEmergencyLink() async {
    final url = _qrUrl;

    if (!_isActive || url == null) return;

    await Clipboard.setData(ClipboardData(text: url));

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Emergency link copied successfully!'),
      ),
    );
  }
  Future<void> _shareQrImage() async {
    if (!_isActive || _qrUrl == null) return;

    try {
      final painter = QrPainter(
        data: _qrUrl!,
        version: QrVersions.auto,
        gapless: true,
        color: Colors.black,
        emptyColor: Colors.white,
      );

      final byteData = await painter.toImageData(
        900,
        format: ui.ImageByteFormat.png,
      );

      if (byteData == null) {
        throw Exception('Unable to generate QR image.');
      }

      final bytes = byteData.buffer.asUint8List();

      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              bytes,
              mimeType: 'image/png',
              name: 'MedVault_Emergency_QR.png',
            ),
          ],
          text: 'MedVault AI Emergency Information QR. '
              'Scan to view the selected emergency information.',
          title: 'MedVault Emergency QR',
        ),
      );
    } catch (e) {
      _message('Unable to share QR image.');
    }
  }

  @override
  void dispose() {
    _expiryTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.dark),
        title: const Text(
          'Emergency QR Access',
          style: TextStyle(
            color: AppColors.dark,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.pale,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.emergency_rounded,
                  size: 42,
                  color: AppColors.teal,
                ),
                SizedBox(height: 12),
                Text(
                  'Emergency Identification',
                  style: TextStyle(
                    color: AppColors.dark,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Share selected emergency information through '
                  'a temporary, secure QR link.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.muted,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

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
                const Text(
                  'SELECT EMERGENCY DETAILS',
                  style: TextStyle(
                    color: AppColors.teal,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Only selected and available fields will be shared.',
                  style: TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 10),

                ..._fields.entries.map((entry) {
                  final value = _profile[entry.key];
                  final available = value != null;

                  return CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    activeColor: AppColors.teal,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(entry.value),
                    subtitle: Text(
                      available ? value : 'Not available in profile',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    value: available && _selected.contains(entry.key),
                    onChanged: !available || _busy
                        ? null
                        : (checked) {
                            setState(() {
                              if (checked == true) {
                                _selected.add(entry.key);
                              } else {
                                _selected.remove(entry.key);
                              }
                            });
                          },
                  );
                }),

                const SizedBox(height: 8),

                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _generateQr,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.teal,
                      foregroundColor: Colors.white,
                    ),
                    icon: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.qr_code_rounded),
                    label: Text(
                      _busy ? 'Please wait...' : 'Generate Emergency QR',
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                if (_isActive && _qrUrl != null) ...[
                  QrImageView(
                    data: _qrUrl!,
                    version: QrVersions.auto,
                    size: 220,
                    backgroundColor: Colors.white,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Emergency QR Generated',
                    style: TextStyle(
                      color: AppColors.teal,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ] else ...[
                  Icon(
                    _revoked
                        ? Icons.block_rounded
                        : _isExpired
                            ? Icons.timer_off_rounded
                            : Icons.qr_code_2_rounded,
                    size: 85,
                    color: _statusColor,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _revoked
                        ? 'QR Access Revoked'
                        : _isExpired
                            ? 'QR Has Expired'
                            : 'No QR Generated',
                    style: TextStyle(
                      color: _statusColor,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],

                const SizedBox(height: 18),

                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.pale,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Access Status',
                        style: TextStyle(
                          color: AppColors.dark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        _status,
                        style: TextStyle(
                          color: _statusColor,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),

                if (_isActive) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Time remaining: $_remainingTime',
                    style: const TextStyle(
                      color: AppColors.dark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Validity: 24 hours',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 18),

                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : _shareQrImage,
                      icon: const Icon(Icons.share_outlined),
                      label: const Text('Share QR Image'),
                    ),
                  ),

                  const SizedBox(height: 8),


                  const SizedBox(height: 8),

                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : _copyEmergencyLink,
                      icon: const Icon(Icons.copy_rounded),
                      label: const Text('Copy Emergency Link'),
                    ),
                  ),

                  const SizedBox(height: 8),

                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : _revokeQr,
                      icon: const Icon(Icons.block_rounded),
                      label: const Text('Revoke QR Access'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.red,
                      ),
                    ),
                  ),
                ],


                if (_qrToken != null) ...[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _busy ? null : _clearQr,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Clear QR'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 18),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.emergencyBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.emergencyBorder),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.shield_outlined, color: AppColors.red),
                    SizedBox(width: 8),
                    Text(
                      'Privacy & Security',
                      style: TextStyle(
                        color: AppColors.dark,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 10),
                Text(
                  '• Only selected fields are stored in the shared record.\n'
                  '• The QR contains a link, not the medical details.\n'
                  '• Anyone with the link can view those selected fields.\n'
                  '• Access expires after 24 hours or when revoked.\n'
                  '• Revocation cannot erase information already copied.\n'
                  '• Do not rely on this demonstration for a real emergency.',
                  style: TextStyle(
                    color: AppColors.dark,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

