import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/constants/app_colors.dart';

class EmergencyQrScreen extends StatefulWidget {
  const EmergencyQrScreen({super.key});

  @override
  State<EmergencyQrScreen> createState() => _EmergencyQrScreenState();
}

class _EmergencyQrScreenState extends State<EmergencyQrScreen> {
  String? _qrToken;

  String _generateToken() {
    final random = Random.secure();
    final bytes = List<int>.generate(
      32,
      (_) => random.nextInt(256),
    );
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  void _generateQr() {
    setState(() {
      _qrToken = _generateToken();
    });
  }

  void _clearQr() {
    setState(() {
      _qrToken = null;
    });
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
                  'Create a demonstration QR identifier '
                  'for your MedVault emergency feature.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.muted,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                if (_qrToken == null) ...[
                  const Icon(
                    Icons.qr_code_2_rounded,
                    size: 100,
                    color: AppColors.teal,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'No demonstration QR generated',
                    style: TextStyle(
                      color: AppColors.dark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ] else ...[
                  QrImageView(
                    data: _qrToken!,
                    version: QrVersions.auto,
                    size: 220,
                    backgroundColor: Colors.white,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Demo QR generated',
                    style: TextStyle(
                      color: AppColors.teal,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: _generateQr,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.teal,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.qr_code_rounded),
                    label: Text(
                      _qrToken == null
                          ? 'Generate Demo QR'
                          : 'Generate New QR',
                    ),
                  ),
                ),
                if (_qrToken != null) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _clearQr,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Clear Demo QR'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.red,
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
              border: Border.all(
                color: AppColors.emergencyBorder,
              ),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      color: AppColors.red,
                    ),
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
                  '• This is a local demonstration only.\n'
                  '• The QR contains a random identifier, '
                  'not medical information.\n'
                  '• It does not open a public medical profile.\n'
                  '• Clearing it does not revoke previously '
                  'copied QR codes.\n'
                  '• Do not use this demo QR in a real emergency.',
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
