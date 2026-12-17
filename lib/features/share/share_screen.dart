import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/report_service.dart';
import 'emergency_qr/emergency_qr_screen.dart';
import 'emergency_information_preview_screen.dart';

class ShareScreen extends StatefulWidget {
  const ShareScreen({super.key});

  @override
  State<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends State<ShareScreen> {
  final ReportService _reportService = ReportService();
  final TextEditingController _searchController =
  TextEditingController();

  final Set<String> _selectedIds = {};

  String _search = '';
  String _category = 'All';
  bool _sharing = false;

  final List<String> _categories = const [
    'All',
    'Lab Result',
    'Prescription',
    'Imaging / X-Ray',
    'Discharge Summary',
    'General',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _message(String message, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor:
        error ? AppColors.red : AppColors.dark,
      ),
    );
  }

  List<QueryDocumentSnapshot<Map<String, dynamic>>> _filter(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> reports,
      ) {
    return reports.where((report) {
      final data = report.data();

      final name = (data['fileName'] ?? '')
          .toString()
          .toLowerCase();

      final description = (data['description'] ?? '')
          .toString()
          .toLowerCase();

      final category =
      (data['category'] ?? 'General').toString();

      final matchesSearch = _search.isEmpty ||
          name.contains(_search) ||
          description.contains(_search) ||
          category.toLowerCase().contains(_search);

      final matchesCategory =
          _category == 'All' || category == _category;

      return matchesSearch && matchesCategory;
    }).toList();
  }

  Future<File> _prepareFile(
      String reportId,
      Map<String, dynamic> data,
      ) async {
    final localPath = (data['localPath'] ?? '').toString();

    if (localPath.isNotEmpty) {
      final localFile = File(localPath);

      if (await localFile.exists()) {
        return localFile;
      }
    }

    final downloadUrl =
    (data['downloadUrl'] ?? '').toString();

    if (downloadUrl.isEmpty) {
      throw Exception(
        'Original file is not available on this device.',
      );
    }

    final originalName =
    (data['fileName'] ?? 'medical_report').toString();

    final safeName = originalName.replaceAll(
      RegExp(r'[<>:"/\\|?*]'),
      '_',
    );

    final temp = await getTemporaryDirectory();

    final shareDirectory = Directory(
      '${temp.path}/medvault_share',
    );

    await shareDirectory.create(recursive: true);

    final extension = safeName.contains('.')
        ? safeName.substring(safeName.lastIndexOf('.'))
        : '';

    final destination = File(
      '${shareDirectory.path}/${reportId}_shared$extension',
    );

    await FirebaseStorage.instance
        .refFromURL(downloadUrl)
        .writeToFile(destination);

    if (!await destination.exists() ||
        await destination.length() == 0) {
      throw Exception('Could not download the report.');
    }

    return destination;
  }

  Future<void> _shareReports(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> reports,
      ) async {
    if (_sharing) return;

    final selected = reports
        .where((report) => _selectedIds.contains(report.id))
        .toList();

    if (selected.isEmpty) {
      _message(
        'Please select at least one report.',
        error: true,
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Confirm Sharing',
            style: TextStyle(
              color: AppColors.dark,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(
            'You selected ${selected.length} '
                '${selected.length == 1 ? 'report' : 'reports'}. '
                'Continue to your phone sharing options?\n\n'
                'Only share private medical records with a trusted recipient. '
                'The recipient may save or forward a copy.',
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 14,
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Cancel', style: TextStyle(color: AppColors.muted, fontSize: 14, fontWeight: FontWeight.w600)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.teal,
                foregroundColor: Colors.white,
              ),
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: const Text('Continue', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _sharing = true);

    try {
      final files = <XFile>[];
      final failed = <String>[];

      for (final report in selected) {
        try {
          final file = await _prepareFile(
            report.id,
            report.data(),
          );

          files.add(XFile(file.path));
        } catch (e) {
          failed.add(
            (report.data()['fileName'] ?? 'Medical report')
                .toString(),
          );

          debugPrint(
            'Share preparation failed for ${report.id}: $e',
          );
        }
      }

      if (files.isEmpty) {
        _message(
          'No selected files were available to share. '
              'Check that the original files still exist.',
          error: true,
        );
        return;
      }

      final result = await SharePlus.instance.share(
        ShareParams(
          title: 'MedVault AI - Health Records',
          subject: 'Medical records from MedVault AI',
          text: 'Medical records shared from MedVault AI. '
              'Please keep this personal information private.',
          files: files,
        ),
      );

      if (!mounted) return;

      if (failed.isNotEmpty) {
        _message(
          '${files.length} file(s) prepared. '
              '${failed.length} file(s) could not be accessed.',
          error: true,
        );
      } else if (result.status == ShareResultStatus.success) {
        _message('Sharing completed by the selected app.');
      } else if (result.status == ShareResultStatus.dismissed) {
        _message('Sharing cancelled.');
      } else {
        _message('Sharing panel opened.');
      }
    } catch (e, stack) {
      debugPrint('Share error: $e\n$stack');

      _message(
        'Could not share the selected reports. Please try again.',
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() => _sharing = false);
      }
    }
  }

  DateTime? _date(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  String _formatDate(dynamic value) {
    final date = _date(value);

    if (date == null) return 'Date unavailable';

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String _formatSize(dynamic value) {
    final bytes = value is num ? value.toDouble() : 0.0;

    if (bytes <= 0) return 'Size unavailable';
    if (bytes < 1024) return '${bytes.toStringAsFixed(0)} B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }

    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  IconData _fileIcon(String type) {
    switch (type.toLowerCase()) {
      case 'pdf':
        return Icons.picture_as_pdf_rounded;
      case 'png':
      case 'jpg':
      case 'jpeg':
        return Icons.image_outlined;
      default:
        return Icons.description_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: const IconThemeData(
          color: AppColors.dark,
        ),
        title: const Text(
          'Share Health Records',
          style: TextStyle(
            color: AppColors.dark,
            fontSize: 24,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
          ),
        ),
      ),
      body: StreamBuilder<
          QuerySnapshot<Map<String, dynamic>>>(
        stream: _reportService.getReports(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _messageState(
              Icons.cloud_off_outlined,
              'Could not load reports',
              'Check your internet connection and sign in again.',
              action: () => setState(() {}),
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppColors.teal,
              ),
            );
          }

          final reports = snapshot.data?.docs ?? [];
          final visible = _filter(reports);

          final selectedCount = reports
              .where((r) => _selectedIds.contains(r.id))
              .length;

          return RefreshIndicator(
            color: AppColors.teal,
            onRefresh: () async {
              await _reportService.getReports().first;
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                18,
                10,
                18,
                35,
              ),
              children: [
                _heroCard(),
                const SizedBox(height: 18),
                _privacyCard(),
                const SizedBox(height: 18),
                _emergencyQrEntryCard(),
                const SizedBox(height: 12),
                _emergencyInformationEntryCard(),
                const SizedBox(height: 26),

                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Choose Medical Records',
                        style: TextStyle(
                          color: AppColors.dark,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    Text(
                      '$selectedCount selected',
                      style: const TextStyle(
                        color: AppColors.teal,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 6),

                const Text(
                  'Select the medical reports you want to send.',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),

                const SizedBox(height: 16),

                _searchAndFilter(),

                const SizedBox(height: 16),

                if (reports.isEmpty)
                  _messageState(
                    Icons.folder_open_outlined,
                    'No saved reports yet',
                    'Upload a report first. Your saved records '
                        'will appear here.',
                  )
                else if (visible.isEmpty)
                  _messageState(
                    Icons.search_off_rounded,
                    'No matching reports',
                    'Try another search or category.',
                  )
                else ...[
                    _selectAllRow(visible),
                    const SizedBox(height: 10),
                    ...visible.map(_reportTile),
                  ],

                const SizedBox(height: 22),

                SizedBox(
                  height: 55,
                  child: FilledButton.icon(
                    onPressed: _sharing || selectedCount == 0
                        ? null
                        : () => _shareReports(reports),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.teal,
                      disabledBackgroundColor: AppColors.border,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: _sharing
                        ? const SizedBox(
                      height: 19,
                      width: 19,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                        : const Icon(Icons.ios_share_rounded, size: 20),
                    label: Text(
                      _sharing
                          ? 'Preparing records...'
                          : selectedCount == 0
                          ? 'Select records to share'
                          : 'Share $selectedCount '
                          '${selectedCount == 1 ? 'record' : 'records'}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                _sharingNote(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _emergencyQrEntryCard() {
    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      child: ListTile(
        leading: const Icon(
          Icons.qr_code_2_rounded,
          color: AppColors.teal,
          size: 32,
        ),
        title: const Text(
          'Emergency QR Access',
          style: TextStyle(
            color: AppColors.dark,
            fontWeight: FontWeight.w900,
          ),
        ),
        subtitle: const Text(
          'Create a demonstration emergency QR code.',
          style: TextStyle(color: AppColors.muted),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios_rounded,
          size: 17,
          color: AppColors.teal,
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const EmergencyQrScreen(),
            ),
          );
        },
      ),
    );
  }
  Widget _heroCard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppColors.teal,
            AppColors.darkTeal,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.teal.withValues(alpha: 0.2),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.ios_share_rounded,
            color: Colors.white,
            size: 36,
          ),
          SizedBox(height: 14),
          Text(
            'Share only what matters.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Choose your saved reports and send copies '
                'through the sharing options on your device.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              height: 1.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emergencyInformationEntryCard() {
    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 8,
        ),
        leading: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: const Color(0xFFEAF8F5),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(
            Icons.health_and_safety_outlined,
            color: Color(0xFF10988B),
          ),
        ),
        title: const Text(
          'Emergency Information Preview',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: const Text(
          'Review your saved emergency and medical details.',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const EmergencyInformationPreviewScreen(),
            ),
          );
        },
      ),
    );
  }
  Widget _privacyCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.pale,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.verified_user_outlined,
            color: AppColors.teal,
            size: 25,
          ),
          SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your records, your choice',
                  style: TextStyle(
                    color: AppColors.dark,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Medical records contain private information. '
                      'Confirm the recipient before sending and '
                      'use a trusted sharing app.',
                  style: TextStyle(
                    color: AppColors.dark,
                    fontSize: 13,
                    height: 1.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _searchAndFilter() {
    return Column(
      children: [
        TextField(
          controller: _searchController,
          style: const TextStyle(fontSize: 14, color: AppColors.dark),
          onChanged: (value) {
            setState(() {
              _search = value.trim().toLowerCase();
            });
          },
          decoration: InputDecoration(
            hintText: 'Search reports by name...',
            hintStyle: const TextStyle(fontSize: 14, color: AppColors.muted),
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: AppColors.muted,
            ),
            suffixIcon: _search.isEmpty
                ? null
                : IconButton(
              onPressed: () {
                _searchController.clear();
                setState(() => _search = '');
              },
              icon: const Icon(Icons.close_rounded),
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              vertical: 15,
              horizontal: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(
                color: AppColors.border,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(
                color: AppColors.border,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(
                color: AppColors.teal,
                width: 1.5,
              ),
            ),
          ),
        ),

        const SizedBox(height: 12),

        DropdownButtonFormField<String>(
          initialValue: _category,
          isExpanded: true,
          style: const TextStyle(fontSize: 14, color: AppColors.dark, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            labelText: 'Filter by category',
            labelStyle: const TextStyle(fontSize: 13, color: AppColors.muted),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(
                color: AppColors.border,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(
                color: AppColors.border,
              ),
            ),
          ),
          items: _categories.map((category) {
            return DropdownMenuItem(
              value: category,
              child: Text(category),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              setState(() => _category = value);
            }
          },
        ),
      ],
    );
  }

  Widget _selectAllRow(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> reports,
      ) {
    final allSelected = reports.isNotEmpty &&
        reports.every((r) => _selectedIds.contains(r.id));

    return Row(
      children: [
        Text(
          '${reports.length} records found',
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const Spacer(),
        TextButton(
          onPressed: () {
            setState(() {
              if (allSelected) {
                for (final report in reports) {
                  _selectedIds.remove(report.id);
                }
              } else {
                _selectedIds.addAll(
                  reports.map((r) => r.id),
                );
              }
            });
          },
          child: Text(
            allSelected ? 'Clear selection' : 'Select all',
            style: const TextStyle(
              color: AppColors.teal,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  Widget _reportTile(
      QueryDocumentSnapshot<Map<String, dynamic>> report,
      ) {
    final data = report.data();

    final name =
    (data['fileName'] ?? 'Medical report').toString();

    final category =
    (data['category'] ?? 'General').toString();

    final type = (data['fileType'] ?? '').toString();

    final selected = _selectedIds.contains(report.id);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            setState(() {
              if (selected) {
                _selectedIds.remove(report.id);
              } else {
                _selectedIds.add(report.id);
              }
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 15,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected
                    ? AppColors.teal
                    : AppColors.border,
                width: selected ? 1.5 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.dark.withValues(alpha: 0.025),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  height: 48,
                  width: 48,
                  decoration: BoxDecoration(
                    color: AppColors.pale,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    _fileIcon(type),
                    color: AppColors.teal,
                    size: 25,
                  ),
                ),

                const SizedBox(width: 14),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.dark,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        category,
                        style: const TextStyle(
                          color: AppColors.teal,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${_formatDate(data['createdAt'])}  Ã¢â‚¬Â¢  '
                            '${_formatSize(data['fileSize'])}',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                Checkbox(
                  value: selected,
                  activeColor: AppColors.teal,
                  onChanged: (value) {
                    setState(() {
                      if (value == true) {
                        _selectedIds.add(report.id);
                      } else {
                        _selectedIds.remove(report.id);
                      }
                    });
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sharingNote() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: AppColors.muted,
            size: 22,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'This sends a copy of the selected files through '
                  'another app. It does not create an expiring link. '
                  'MedVault cannot revoke a copy after it has been sent.',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _messageState(
      IconData icon,
      String title,
      String message, {
        VoidCallback? action,
      }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 22,
        vertical: 30,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.teal, size: 42),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.dark,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          if (action != null) ...[
            const SizedBox(height: 14),
            TextButton(
              onPressed: action,
              child: const Text('Retry', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            ),
          ],
        ],
      ),
    );
  }
}

