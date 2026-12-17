import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/services/preferences_service.dart';
import '../../core/services/report_service.dart';
import '../ai_assistant/ai_assistant_screen.dart';
import 'report_viewer_screen.dart';
import 'upload_screen.dart';
import 'health_trends_screen.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final ReportService _reportService = ReportService();
  final TextEditingController _searchController = TextEditingController();

  String _selectedFilter = 'All';
  String _searchQuery = '';
  String _sortOrder = 'Newest first';
  String? _openingReportId;
  String? _deletingReportId;
  String? _renamingReportId;

  String _tr(String key) {
    return AppStrings.get(PreferencesService.instance.language, key);
  }

  String _localLabel(String english, String romanUrdu, String urdu) {
    switch (PreferencesService.instance.language) {
      case 'urdu':
        return urdu;
      case 'roman_urdu':
        return romanUrdu;
      default:
        return english;
    }
  }

  final List<String> _filters = [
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

  void _showMessage(String message, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        backgroundColor: error ? AppColors.red : AppColors.dark,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<List<Map<String, dynamic>>> _loadLocalReports() async {
    final user = FirebaseAuth.instance.currentUser;
    debugPrint('Diagnostic: user is null: ${user == null}');
    if (user == null) return [];
    debugPrint('Diagnostic: user UID prefix: ${user.uid.length >= 6 ? user.uid.substring(0, 6) : user.uid}...');
    try {
      final reports = await _reportService.getLocalReports(user.uid);
      debugPrint('Diagnostic: local reports count: ${reports.length}');
      for (final r in reports) {
        final id = r['reportId'] ?? r['report_id'];
        final path = (r['localPath'] ?? '').toString();
        final name = r['fileName'];
        final exists = path.isNotEmpty ? File(path).existsSync() : false;
        debugPrint('Diagnostic: report id present: ${id != null}, hasLocalPath: ${path.isNotEmpty}, fileName present: ${name != null}, fileExists: $exists');
      }
      return reports;
    } catch (e, st) {
      debugPrint('Diagnostic: error loading local reports: $e\n$st');
      return [];
    }
  }

  List<Map<String, dynamic>> _filterReportsList(
    List<Map<String, dynamic>> documents,
  ) {
    final results = documents.where((data) {
      final name = (data['fileName'] ?? '').toString().toLowerCase();
      final category = (data['category'] ?? 'General').toString();
      final description = (data['description'] ?? '').toString().toLowerCase();
      final extractedText = (data['extractedText'] ?? '')
          .toString()
          .toLowerCase();
      final ocrText = (data['ocrText'] ?? '').toString().toLowerCase();

      final matchesSearch =
          _searchQuery.isEmpty ||
          name.contains(_searchQuery) ||
          category.toLowerCase().contains(_searchQuery) ||
          description.contains(_searchQuery) ||
          extractedText.contains(_searchQuery) ||
          ocrText.contains(_searchQuery);

      final matchesCategory =
          _selectedFilter == 'All' || category == _selectedFilter;

      return matchesSearch && matchesCategory;
    }).toList();

    DateTime reportDate(Map<String, dynamic> data) {
      final value = data['createdAt'];

      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      if (value is String) {
        return DateTime.tryParse(value) ?? DateTime(1970);
      }

      return DateTime(1970);
    }

    results.sort((a, b) {
      if (_sortOrder == 'Name A-Z') {
        final nameA = (a['fileName'] ?? '').toString().toLowerCase();
        final nameB = (b['fileName'] ?? '').toString().toLowerCase();
        return nameA.compareTo(nameB);
      }

      final comparison = reportDate(a).compareTo(reportDate(b));

      return _sortOrder == 'Oldest first' ? comparison : -comparison;
    });

    return results;
  }

  Future<void> _openReport(String documentId, Map<String, dynamic> data) async {
    if (_openingReportId != null || _deletingReportId != null) {
      return;
    }

    setState(() => _openingReportId = documentId);

    try {
      final reportId = (data['reportId'] ?? documentId).toString();
      final fileName = (data['fileName'] ?? 'Medical report').toString();
      final fileType = (data['fileType'] ?? '').toString();

      final file = await _reportService.resolveReportFile(data, reportId);

      if (file == null || !await file.exists()) {
        _showMessage(
          'This report is not available on this device or cloud.',
          error: true,
        );
        return;
      }

      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ReportViewerScreen(
            filePath: file.path,
            fileName: fileName,
            fileType: fileType,
            structuredData: data['structuredData'] is Map<String, dynamic>
                ? data['structuredData'] as Map<String, dynamic>
                : (data['structuredData'] is Map
                    ? Map<String, dynamic>.from(data['structuredData'])
                    : null),
          ),
        ),
      );
    } catch (e) {
      _showMessage(
        'Could not open this report. Please check the file and connection.',
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() => _openingReportId = null);
      }
    }
  }

  Future<void> _shareSingleReport(
    String documentId,
    Map<String, dynamic> data,
  ) async {
    try {
      _showMessage('Preparing report for sharing...');
      final reportId = (data['reportId'] ?? documentId).toString();
      final file = await _reportService.resolveReportFile(data, reportId);

      if (file != null && await file.exists()) {
        await SharePlus.instance.share(
          ShareParams(
            title: 'MedVault AI - Share Report',
            subject: (data['fileName'] ?? 'Medical Report').toString(),
            text: 'Medical report shared from MedVault AI.',
            files: [XFile(file.path)],
          ),
        );
      } else {
        _showMessage('Original file is not available to share.', error: true);
      }
    } catch (e) {
      _showMessage('Could not share report: $e', error: true);
    }
  }

  Future<void> _deleteReport(
    String documentId,
    Map<String, dynamic> data,
  ) async {
    if (_deletingReportId != null || _openingReportId != null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        title: Text(
          'Delete report?',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: const Text(
          'This report will be removed from your MedVault library. '
          'This action cannot be undone.',
          style: TextStyle(color: AppColors.muted, fontSize: 14),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.muted, fontSize: 14),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Delete',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _deletingReportId = documentId);

    try {
      final reportId = (data['reportId'] ?? documentId).toString();
      final localPath = (data['localPath'] ?? '').toString();
      final downloadUrl = (data['downloadUrl'] ?? '').toString();
      final user = FirebaseAuth.instance.currentUser;
      final uid = user?.uid ?? '';

      await _reportService.deleteReport(
        uid,
        reportId,
        localPath,
        downloadUrl: downloadUrl.isEmpty ? null : downloadUrl,
      );

      _showMessage('Report deleted successfully.');
    } catch (e) {
      _showMessage(
        'Could not delete this report. Please try again.',
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() => _deletingReportId = null);
      }
    }
  }

  Future<void> _renameReport(
    String documentId,
    Map<String, dynamic> data,
  ) async {
    final currentName = (data['fileName'] ?? 'Medical report').toString();

    final extension = currentName.contains('.')
        ? currentName.substring(currentName.lastIndexOf('.'))
        : '';

    final initialName = extension.isEmpty
        ? currentName
        : currentName.substring(0, currentName.lastIndexOf('.'));

    var enteredName = initialName;

    final savedName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Rename report',
          style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold),
        ),
        content: TextFormField(
          initialValue: initialName,
          onChanged: (value) => enteredName = value,
          autofocus: true,
          maxLength: 100,
          decoration: InputDecoration(
            labelText: 'Report name',
            hintText: 'Enter a new name',
            suffixText: extension.isEmpty ? null : extension,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onFieldSubmitted: (_) {
            Navigator.pop(dialogContext, enteredName.trim());
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.teal),
            onPressed: () {
              Navigator.pop(dialogContext, enteredName.trim());
            },
            child: const Text('Save name'),
          ),
        ],
      ),
    );

    if (savedName == null || !mounted) return;

    final cleanName = savedName.trim();

    if (cleanName.isEmpty) {
      _showMessage('Please enter a report name.', error: true);
      return;
    }

    final newName =
        extension.isNotEmpty &&
            !cleanName.toLowerCase().endsWith(extension.toLowerCase())
        ? '$cleanName$extension'
        : cleanName;

    if (newName == currentName) return;

    setState(() => _renamingReportId = documentId);

    try {
      final reportId = (data['reportId'] ?? documentId).toString();

      await _reportService.renameReport(reportId, newName);

      _showMessage('Report renamed successfully.');
    } catch (e) {
      _showMessage('Could not rename report. Please try again.', error: true);
    } finally {
      if (mounted) {
        setState(() => _renamingReportId = null);
      }
    }
  }

  Future<void> _showReportDetails(
    String documentId,
    Map<String, dynamic> data,
  ) async {
    final name = (data['fileName'] ?? 'Medical report').toString();
    final category = (data['category'] ?? 'General').toString();
    final description = (data['description'] ?? '').toString();
    final extractedText = (data['extractedText'] ?? '').toString();
    final ocrStatus = (data['ocrStatus'] ?? 'unknown').toString();
    final fileType = (data['fileType'] ?? 'Unknown').toString();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Report Details',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 14),
                _detailRow('Category', category),
                _detailRow('File type', fileType.toUpperCase()),
                _detailRow('Date saved', _formatDate(data['createdAt'])),
                _detailRow('File size', _formatSize(data['fileSize'])),
                _detailRow('OCR status', ocrStatus),
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  const Text(
                    'Description',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    description,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                const Divider(color: AppColors.border),
                const SizedBox(height: 12),
                const Text(
                  'Extracted Text (OCR)',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxHeight: 260),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      extractedText.isEmpty
                          ? 'No text was extracted from this report.'
                          : extractedText,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'OCR may misread medical terms, numbers or units. '
                  'Always compare this text with the original report.',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text(
              'Close',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.teal,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(dialogContext);
              _openReport(documentId, data);
            },
            icon: const Icon(Icons.open_in_new_rounded, size: 18),
            label: const Text(
              'Open Original',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _askAIAboutReport(Map<String, dynamic> data) {
    final name = (data['fileName'] ?? 'Medical report').toString();
    final category = (data['category'] ?? 'General').toString();
    final description = (data['description'] ?? '').toString();
    final extractedText = (data['extractedText'] ?? '').toString().trim();

    final reportContext =
        '''
REPORT NAME: $name
CATEGORY: $category
DESCRIPTION: $description

<REPORT_OCR_TEXT>
${extractedText.isEmpty ? 'No OCR text is available for this report.' : extractedText}
</REPORT_OCR_TEXT>

REPORT ASSISTANCE INSTRUCTIONS:
- Use the extracted report text when answering report-specific questions.
- Explain medical terminology in simple language.
- Do not invent values, units, dates, or findings.
- If requested information is not present, clearly say so.
- Mention when OCR text may be incomplete or inaccurate.
- Do not diagnose any medical condition.
- Do not recommend treatment or medication.
- Suggest useful questions the user can ask a healthcare professional.
''';

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AIAssistantScreen(initialReportContext: reportContext),
      ),
    );
  }

  String _formatDate(dynamic value) {
    DateTime? date;

    if (value is Timestamp) {
      date = value.toDate();
    } else if (value is DateTime) {
      date = value;
    } else if (value is String) {
      date = DateTime.tryParse(value);
    }

    if (date == null) return 'Date unavailable';

    final localDate = date.toLocal();
    final day = localDate.day.toString().padLeft(2, '0');
    final month = localDate.month.toString().padLeft(2, '0');

    return '$day/$month/${localDate.year}';
  }

  String _formatSize(dynamic value) {
    final bytes = value is num ? value.toDouble() : 0.0;

    if (bytes <= 0) return 'Size unavailable';
    if (bytes < 1024) return '${bytes.toStringAsFixed(0)} B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }

    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  IconData _fileIcon(Map<String, dynamic> data) {
    final type = (data['fileType'] ?? '').toString().toLowerCase();
    final name = (data['fileName'] ?? '').toString().toLowerCase();

    if (type.contains('pdf') || name.endsWith('.pdf')) {
      return Icons.picture_as_pdf_rounded;
    }

    if (type.contains('image') ||
        name.endsWith('.jpg') ||
        name.endsWith('.jpeg') ||
        name.endsWith('.png')) {
      return Icons.image_rounded;
    }

    return Icons.description_rounded;
  }

  Color _fileColor(Map<String, dynamic> data) {
    final type = (data['fileType'] ?? '').toString().toLowerCase();
    final name = (data['fileName'] ?? '').toString().toLowerCase();

    if (type.contains('pdf') || name.endsWith('.pdf')) {
      return const Color(0xFFD9534F);
    }

    if (type.contains('image') ||
        name.endsWith('.jpg') ||
        name.endsWith('.jpeg') ||
        name.endsWith('.png')) {
      return AppColors.teal;
    }

    return const Color(0xFF7185A5);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: PreferencesService.instance.textDirection,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: FutureBuilder<List<Map<String, dynamic>>>(
                  future: _loadLocalReports(),
                  builder: (context, localSnapshot) {
                    final localReportsList = localSnapshot.data ?? [];

                    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: _reportService.getReports(),
                      builder: (context, snapshot) {
                        final cloudDocs = snapshot.data?.docs ?? [];
                        final mergedMap = <String, Map<String, dynamic>>{};

                        for (final local in localReportsList) {
                          final id = (local['reportId'] ?? '').toString();
                          if (id.isNotEmpty) {
                            mergedMap[id] = Map<String, dynamic>.from(local);
                          }
                        }

                        for (final doc in cloudDocs) {
                          final data = doc.data();
                          final id = (data['reportId'] ?? doc.id).toString();
                          if (mergedMap.containsKey(id)) {
                            final existing = mergedMap[id]!;
                            final localPath = (existing['localPath'] ?? '').toString();
                            if (localPath.isNotEmpty && File(localPath).existsSync()) {
                              data['localPath'] = localPath;
                            }
                            if (existing['structuredData'] != null && data['structuredData'] == null) {
                              data['structuredData'] = existing['structuredData'];
                            }
                            mergedMap[id] = data;
                          } else {
                            mergedMap[id] = Map<String, dynamic>.from(data);
                          }
                        }

                        final allReportsData = mergedMap.values.toList();

                        if (allReportsData.isEmpty &&
                            snapshot.hasError &&
                            localReportsList.isEmpty) {
                          return _buildErrorState();
                        }

                        if (allReportsData.isEmpty &&
                            snapshot.connectionState == ConnectionState.waiting &&
                            localSnapshot.connectionState == ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(color: AppColors.teal),
                          );
                        }

                        if (allReportsData.isEmpty) {
                          return Column(
                            children: [
                              _buildHealthTrendsButton(),
                              _buildFilters(),
                              _buildSortControl(),
                              Expanded(child: _buildEmptyState()),
                            ],
                          );
                        }

                        final reports = _filterReportsList(allReportsData);

                        return Column(
                          children: [
                            _buildSummary(allReportsData.length),
                            _buildHealthTrendsButton(),
                            _buildFilters(),
                            _buildSortControl(),
                            Expanded(
                              child: reports.isEmpty
                                  ? _buildNoResults()
                                  : ListView.separated(
                                      padding: const EdgeInsets.fromLTRB(
                                        20,
                                        8,
                                        20,
                                        110,
                                      ),
                                      itemCount: reports.length,
                                      separatorBuilder: (_, index) =>
                                          const SizedBox(height: 12),
                                      itemBuilder: (context, index) {
                                        final data = reports[index];
                                        final docId = (data['reportId'] ?? '').toString();
                                        return _buildReportCard(
                                          docId,
                                          data,
                                        );
                                      },
                                    ),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onNavigatorPush(...)
        ),
      ),
    );
  }