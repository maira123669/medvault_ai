import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:open_filex/open_filex.dart';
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
  final ReportService service = ReportService();
  final TextEditingController searchController = TextEditingController();
  String filter = 'All';

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
    }
  }

  Future<void> openReport(String path) async {
    if (path.isEmpty || !await File(path).exists()) {
      _showMessage('File is not stored locally on this device.');
      return;
    }
    await OpenFilex.open(path);
  }

  Future<void> deleteReport(String id, String path, {String? downloadUrl}) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Report?'),
        content: const Text(
          'This document will be permanently removed from your medical vault.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await service.deleteReport(id, path, downloadUrl: downloadUrl);
      _showMessage('Report deleted successfully.');
    } catch (e) {
      _showMessage('Delete failed: $e');
    }
  }

  void _askAIAboutReport(String fileName, String category, String description) {
    final contextText = '''
Report Name: $fileName
Category: $category
Description: $description
''';
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AIAssistantScreen(initialReportContext: contextText),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Medical Vault',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: AppColors.dark,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'All saved medical reports in one place.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                      FilledButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const UploadScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.upload_file, size: 18),
                        label: const Text('Upload'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.teal,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Search reports by name or notes...',
                      prefixIcon: const Icon(Icons.search, color: AppColors.teal),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: ['All', 'PDF', 'Images', 'Lab Result', 'Prescription'].map((value) {
                        final selected = filter == value;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(value),
                            selected: selected,
                            onSelected: (_) => setState(() => filter = value),
                            selectedColor: AppColors.pale,
                            labelStyle: TextStyle(
                              color: selected ? AppColors.teal : AppColors.muted,
                              fontWeight: FontWeight.w700,
                            ),
                            side: BorderSide(
                              color: selected ? AppColors.teal : AppColors.border,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: service.getReports(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(child: Text('Unable to load reports.'));
                  }

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.teal),
                    );
                  }

                  final docs = snapshot.data?.docs ?? [];
                  final query = searchController.text.trim().toLowerCase();

                  final filtered = docs.where((doc) {
                    final data = doc.data();
                    final name = (data['fileName'] ?? '').toString().toLowerCase();
                    final type = (data['fileType'] ?? '').toString().toLowerCase();
                    final category = (data['category'] ?? '').toString().toLowerCase();
                    final desc = (data['description'] ?? '').toString().toLowerCase();

                    final matchesSearch = name.contains(query) || desc.contains(query);
                    bool matchesFilter = true;

                    if (filter == 'PDF') {
                      matchesFilter = type == 'pdf';
                    } else if (filter == 'Images') {
                      matchesFilter = ['png', 'jpg', 'jpeg'].contains(type);
                    } else if (filter != 'All') {
                      matchesFilter = category == filter.toLowerCase();
                    }

                    return matchesSearch && matchesFilter;
                  }).toList();

                  if (filtered.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.folder_open_outlined,
                              size: 56,
                              color: AppColors.teal,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              docs.isEmpty ? 'Your vault is empty' : 'No matching reports',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.dark,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              docs.isEmpty
                                  ? 'Upload your first medical report to keep it safe.'
                                  : 'Try adjusting your search query or filter chip.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: AppColors.muted, fontSize: 13),
                            ),
                            if (docs.isEmpty) ...[
                              const SizedBox(height: 18),
                              FilledButton.icon(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const UploadScreen(),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.upload_file),
                                label: const Text('Upload Report'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.teal,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final doc = filtered[index];
                      final data = doc.data();
                      final name = (data['fileName'] ?? 'Medical Report').toString();
                      final type = (data['fileType'] ?? '').toString().toLowerCase();
                      final category = (data['category'] ?? 'General').toString();
                      final description = (data['description'] ?? '').toString();
                      final path = (data['localPath'] ?? '').toString();
                      final downloadUrl = (data['downloadUrl'] ?? '').toString();
                      final size = data['fileSize'] is num ? (data['fileSize'] as num).toInt() : 0;

                      final sizeText = size >= 1024 * 1024
                          ? '${(size / (1024 * 1024)).toStringAsFixed(1)} MB'
                          : '${(size / 1024).toStringAsFixed(0)} KB';

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.border),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.dark.withValues(alpha: 0.03),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ListTile(
                          onTap: () => openReport(path),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          leading: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: AppColors.pale,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              type == 'pdf' ? Icons.picture_as_pdf_outlined : Icons.image_outlined,
                              color: AppColors.teal,
                              size: 26,
                            ),
                          ),
                          title: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.dark,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$category • ${type.toUpperCase()} • $sizeText',
                                  style: const TextStyle(
                                    color: AppColors.teal,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (description.isNotEmpty)
                                  Text(
                                    description,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: AppColors.muted, fontSize: 11),
                                  ),
                              ],
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.auto_awesome, color: AppColors.teal, size: 20),
                                tooltip: 'Explain with AI',
                                onPressed: () => _askAIAboutReport(name, category, description),
                              ),
                              PopupMenuButton<String>(
                                onSelected: (val) {
                                  if (val == 'open') {
                                    openReport(path);
                                  } else if (val == 'ai') {
                                    _askAIAboutReport(name, category, description);
                                  } else if (val == 'delete') {
                                    deleteReport(doc.id, path, downloadUrl: downloadUrl);
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: 'open',
                                    child: Row(
                                      children: [
                                        Icon(Icons.visibility_outlined, size: 18, color: AppColors.dark),
                                        SizedBox(width: 8),
                                        Text('Open Report'),
                                      ],
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: 'ai',
                                    child: Row(
                                      children: [
                                        Icon(Icons.auto_awesome, size: 18, color: AppColors.teal),
                                        SizedBox(width: 8),
                                        Text('Explain with AI'),
                                      ],
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Row(
                                      children: [
                                        Icon(Icons.delete_outline, size: 18, color: AppColors.red),
                                        SizedBox(width: 8),
                                        Text('Delete Report', style: TextStyle(color: AppColors.red)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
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
}
