import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/services/report_service.dart';
import '../reports/report_viewer_screen.dart';

class OfflineWorkspaceScreen extends StatefulWidget {
  final Map<String, String> account;
  final VoidCallback onReturnToLogin;

  const OfflineWorkspaceScreen({
    super.key,
    required this.account,
    required this.onReturnToLogin,
  });

  @override
  State<OfflineWorkspaceScreen> createState() =>
      _OfflineWorkspaceScreenState();
}

class _OfflineWorkspaceScreenState
    extends State<OfflineWorkspaceScreen> {
  late Future<List<Map<String, dynamic>>> _reportsFuture;

  static const Color teal = Color(0xFF10988B);
  static const Color dark = Color(0xFF173E3B);
  static const Color background = Color(0xFFF7FBFA);

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  void _loadReports() {
    final uid = widget.account['uid'] ?? '';
    _reportsFuture = ReportService().getLocalReports(uid);
  }

  String _dateLabel(dynamic value) {
    if (value == null) return 'Date unavailable';

    try {
      final date = DateTime.parse(value.toString()).toLocal();
      return '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year}';
    } catch (_) {
      return 'Date unavailable';
    }
  }

  Future<void> _openReport(Map<String, dynamic> report) async {
    final path = report['localPath']?.toString() ?? '';
    final name = report['fileName']?.toString() ?? 'Report';
    final type = report['fileType']?.toString() ?? '';

    if (path.isEmpty || !await File(path).exists()) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This report is not available on this device.'),
        ),
      );
      return;
    }

    if (!mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReportViewerScreen(
          filePath: path,
          fileName: name,
          fileType: type,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.account['displayName'] ?? 'User';
    final email = widget.account['email'] ?? '';

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: dark,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'Offline Workspace',
          style: TextStyle(
            color: dark,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Return to sign in',
            onPressed: widget.onReturnToLogin,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F7F3),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: teal.withValues(alpha: 0.2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.wifi_off_rounded, color: teal),
                      SizedBox(width: 8),
                      Text(
                        'OFFLINE MODE',
                        style: TextStyle(
                          color: teal,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Welcome, $name',
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: dark,
                    ),
                  ),
                  if (email.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      email,
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                  ],
                  const SizedBox(height: 12),
                  const Text(
                    'You are using locally saved information. '
                    'Cloud services and online features are unavailable '
                    'until you sign in again with internet access.',
                    style: TextStyle(
                      color: dark,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'My Saved Reports',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: dark,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: _reportsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(color: teal),
                    );
                  }

                  if (snapshot.hasError) {
                    return _message(
                      Icons.lock_outline_rounded,
                      'Local reports could not be opened.',
                      'Your saved encryption key or local data may be '
                          'unavailable. Your data has not been replaced.',
                    );
                  }

                  final reports = snapshot.data ?? [];

                  if (reports.isEmpty) {
                    return _message(
                      Icons.folder_open_rounded,
                      'No saved reports found',
                      'Reports saved locally on this device will appear here.',
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    itemCount: reports.length,
                    itemBuilder: (context, index) {
                      final report = reports[index];
                      final fileName =
                          report['fileName']?.toString() ?? 'Report';
                      final category =
                          report['category']?.toString() ?? 'Medical Report';
                      final localPath =
                          report['localPath']?.toString() ?? '';
                      final available = localPath.isNotEmpty &&
                          File(localPath).existsSync();

                      return Card(
                        color: Colors.white,
                        elevation: 1,
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(14),
                          leading: Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F7F3),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              fileName.toLowerCase().endsWith('.pdf')
                                  ? Icons.picture_as_pdf_rounded
                                  : Icons.image_rounded,
                              color: teal,
                            ),
                          ),
                          title: Text(
                            fileName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: dark,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              '$category\n${_dateLabel(report['createdAt'])}'
                              '\n${available ? 'Available offline' : 'File unavailable'}',
                              style: TextStyle(
                                color: Colors.grey.shade700,
                                height: 1.5,
                              ),
                            ),
                          ),
                          isThreeLine: true,
                          trailing: Icon(
                            available
                                ? Icons.chevron_right_rounded
                                : Icons.cloud_off_rounded,
                            color: available ? teal : Colors.grey,
                          ),
                          onTap: available
                              ? () => _openReport(report)
                              : null,
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _message(IconData icon, String title, String subtitle) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 54, color: teal),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: dark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey.shade700,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
