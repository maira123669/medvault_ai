import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/report_service.dart';
import '../ai_assistant/ai_assistant_screen.dart';
import 'upload_screen.dart';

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
  String? _openingReportId;
  String? _deletingReportId;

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
        content: Text(message),
        backgroundColor: error ? AppColors.red : AppColors.dark,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  List<QueryDocumentSnapshot<Map<String, dynamic>>> _filterReports(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
  ) {
    return documents.where((document) {
      final data = document.data();

      final name = (data['fileName'] ?? '').toString().toLowerCase();
      final category = (data['category'] ?? 'General').toString();
      final description = (data['description'] ?? '').toString().toLowerCase();

      final matchesSearch =
          _searchQuery.isEmpty ||
          name.contains(_searchQuery) ||
          category.toLowerCase().contains(_searchQuery) ||
          description.contains(_searchQuery);

      final matchesCategory =
          _selectedFilter == 'All' || category == _selectedFilter;

      return matchesSearch && matchesCategory;
    }).toList();
  }

  Future<void> _openReport(String documentId, Map<String, dynamic> data) async {
    if (_openingReportId != null || _deletingReportId != null) return;

    setState(() => _openingReportId = documentId);

    try {
      final fileName = (data['fileName'] ?? 'Medical report').toString();
      final localPath = (data['localPath'] ?? '').toString();

      File? file;

      if (localPath.isNotEmpty) {
        final localFile = File(localPath);
        if (await localFile.exists()) {
          file = localFile;
        }
      }

      if (file == null) {
        final downloadUrl = (data['downloadUrl'] ?? '').toString();

        if (downloadUrl.isEmpty) {
          _showMessage(
            'This report is not available on this device or cloud.',
            error: true,
          );
          return;
        }

        final temporaryDirectory = await getTemporaryDirectory();

        final safeName = fileName.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');

        final downloadedFile = File('${temporaryDirectory.path}/$safeName');

        await FirebaseStorage.instance
            .refFromURL(downloadUrl)
            .writeToFile(downloadedFile);

        file = downloadedFile;
      }

      if (!mounted) return;

      final result = await OpenFilex.open(file.path);

      if (result.type != ResultType.done) {
        _showMessage(
          result.message.isNotEmpty
              ? result.message
              : 'Unable to open this file.',
          error: true,
        );
      }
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

  Future<void> _deleteReport(
    String documentId,
    Map<String, dynamic> data,
  ) async {
    if (_deletingReportId != null || _openingReportId != null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete report?'),
        content: const Text(
          'This report will be removed from your MedVault library. '
          'This action cannot be undone.',
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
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

      await _reportService.deleteReport(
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
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Report Details',
          style: TextStyle(color: AppColors.dark, fontWeight: FontWeight.w800),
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
                  style: const TextStyle(
                    color: AppColors.dark,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 12),
                _detailRow('Category', category),
                _detailRow('File type', fileType.toUpperCase()),
                _detailRow('Date saved', _formatDate(data['createdAt'])),
                _detailRow('File size', _formatSize(data['fileSize'])),
                _detailRow('OCR status', ocrStatus),
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Description',
                    style: TextStyle(
                      color: AppColors.dark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    description,
                    style: const TextStyle(color: AppColors.muted, height: 1.4),
                  ),
                ],
                const SizedBox(height: 18),
                const Divider(color: AppColors.border),
                const SizedBox(height: 10),
                const Text(
                  'Extracted Text (OCR)',
                  style: TextStyle(
                    color: AppColors.dark,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxHeight: 260),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      extractedText.isEmpty
                          ? 'No text was extracted from this report.'
                          : extractedText,
                      style: const TextStyle(
                        color: AppColors.dark,
                        fontSize: 12,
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
                    fontSize: 11,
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
              style: TextStyle(color: AppColors.muted),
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
            icon: const Icon(Icons.open_in_new_rounded, size: 17),
            label: const Text('Open Original'),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 95,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.dark,
                fontSize: 12,
                fontWeight: FontWeight.w600,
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
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _reportService.getReports(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.teal),
                    );
                  }

                  if (snapshot.hasError) {
                    return _buildErrorState();
                  }

                  final documents = snapshot.data?.docs ?? [];

                  if (documents.isEmpty) {
                    return _buildEmptyState();
                  }

                  final reports = _filterReports(documents);

                  return Column(
                    children: [
                      _buildSummary(documents.length),
                      _buildFilters(),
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
                                  final document = reports[index];

                                  return _buildReportCard(
                                    document.id,
                                    document.data(),
                                  );
                                },
                              ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const UploadScreen()),
          );
        },
        backgroundColor: AppColors.teal,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add Report',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 44,
                width: 44,
                decoration: BoxDecoration(
                  color: AppColors.pale,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.folder_copy_rounded,
                  color: AppColors.teal,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'My Health Records',
                      style: TextStyle(
                        color: AppColors.dark,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Your medical documents in one place',
                      style: TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _searchController,
            onChanged: (value) {
              setState(() => _searchQuery = value.trim().toLowerCase());
            },
            decoration: InputDecoration(
              hintText: 'Search reports...',
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.muted,
              ),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                      icon: const Icon(Icons.close_rounded),
                    )
                  : null,
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(color: AppColors.teal, width: 1.4),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary(int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.teal, AppColors.darkTeal],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Container(
              height: 45,
              width: 45,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.folder_special_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$count ${count == 1 ? 'Report' : 'Reports'}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Saved in your health vault',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.verified_user_outlined,
              color: Colors.white70,
              size: 25,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return SizedBox(
      height: 47,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: _filters.length,
        separatorBuilder: (_, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final filter = _filters[index];
          final selected = _selectedFilter == filter;

          return ChoiceChip(
            label: Text(filter),
            selected: selected,
            onSelected: (_) {
              setState(() => _selectedFilter = filter);
            },
            selectedColor: AppColors.teal,
            backgroundColor: Colors.white,
            labelStyle: TextStyle(
              color: selected ? Colors.white : AppColors.dark,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
            side: BorderSide(
              color: selected ? AppColors.teal : AppColors.border,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            showCheckmark: false,
          );
        },
      ),
    );
  }

  Widget _buildReportCard(String documentId, Map<String, dynamic> data) {
    final name = (data['fileName'] ?? 'Medical document').toString();
    final category = (data['category'] ?? 'General').toString();
    final date = _formatDate(data['createdAt']);
    final size = _formatSize(data['fileSize']);
    final color = _fileColor(data);
    final isOpening = _openingReportId == documentId;
    final isDeleting = _deletingReportId == documentId;
    final isBusy = isOpening || isDeleting;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                height: 48,
                width: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(_fileIcon(data), color: color, size: 25),
              ),
              const SizedBox(width: 12),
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
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      category,
                      style: const TextStyle(
                        color: AppColors.teal,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                enabled: !isBusy,
                icon: const Icon(
                  Icons.more_vert_rounded,
                  color: AppColors.muted,
                ),
                onSelected: (value) {
                  if (value == 'details') {
                    _showReportDetails(documentId, data);
                  } else if (value == 'open') {
                    _openReport(documentId, data);
                  } else if (value == 'delete') {
                    _deleteReport(documentId, data);
                  } else if (value == 'ai') {
                    _askAIAboutReport(data);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'details',
                    child: ListTile(
                      leading: Icon(Icons.article_outlined),
                      title: Text('View details'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'open',
                    child: ListTile(
                      leading: Icon(Icons.open_in_new_rounded),
                      title: Text('Open report'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'ai',
                    child: ListTile(
                      leading: Icon(Icons.auto_awesome_rounded),
                      title: Text('Ask AI'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      leading: Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.red,
                      ),
                      title: Text(
                        'Delete',
                        style: TextStyle(color: AppColors.red),
                      ),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 13),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 11),
          Row(
            children: [
              const Icon(
                Icons.calendar_today_rounded,
                size: 13,
                color: AppColors.muted,
              ),
              const SizedBox(width: 5),
              Text(
                date,
                style: const TextStyle(color: AppColors.muted, fontSize: 11),
              ),
              const SizedBox(width: 14),
              const Icon(
                Icons.storage_rounded,
                size: 13,
                color: AppColors.muted,
              ),
              const SizedBox(width: 5),
              Text(
                size,
                style: const TextStyle(color: AppColors.muted, fontSize: 11),
              ),
              const Spacer(),
              if (isBusy)
                const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.teal,
                  ),
                )
              else
                TextButton.icon(
                  onPressed: () => _showReportDetails(documentId, data),
                  icon: const Icon(Icons.visibility_outlined, size: 16),
                  label: const Text('View'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.teal,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 100,
              width: 100,
              decoration: const BoxDecoration(
                color: AppColors.pale,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.folder_open_rounded,
                size: 48,
                color: AppColors.teal,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Your health vault is empty',
              style: TextStyle(
                color: AppColors.dark,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Upload your first medical report to keep your health '
              'documents organized in one place.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const UploadScreen()),
                );
              },
              icon: const Icon(Icons.add_rounded),
              label: const Text('Upload first report'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.teal,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoResults() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.search_off_rounded,
              size: 52,
              color: AppColors.muted,
            ),
            const SizedBox(height: 12),
            const Text(
              'No matching reports',
              style: TextStyle(
                color: AppColors.dark,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Try another search term or category.',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            TextButton(
              onPressed: () {
                _searchController.clear();
                setState(() {
                  _searchQuery = '';
                  _selectedFilter = 'All';
                });
              },
              child: const Text(
                'Clear filters',
                style: TextStyle(color: AppColors.teal),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 52,
              color: AppColors.muted,
            ),
            const SizedBox(height: 14),
            const Text(
              'Unable to load reports',
              style: TextStyle(
                color: AppColors.dark,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 7),
            const Text(
              'Please check your connection and try again.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => setState(() {}),
              style: FilledButton.styleFrom(backgroundColor: AppColors.teal),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
