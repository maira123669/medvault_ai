import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/injury_monitor_storage.dart';

class InjuryHistoryScreen extends StatefulWidget {
  const InjuryHistoryScreen({super.key});

  @override
  State<InjuryHistoryScreen> createState() => _InjuryHistoryScreenState();
}

class _InjuryHistoryScreenState extends State<InjuryHistoryScreen> {
  late Future<List<Map<String, dynamic>>> _historyFuture;
  final Set<String> _selectedIds = {};

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  void _loadHistory() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    _historyFuture = uid == null
        ? Future.value([])
        : InjuryMonitorStorage.instance.getSessions(uid);
  }

  String _id(Map<String, dynamic> session) =>
      session['sessionId'].toString();

  void _toggleSelection(Map<String, dynamic> session) {
    final id = _id(session);

    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else if (_selectedIds.length < 2) {
        _selectedIds.add(id);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Select only two photos for comparison.'),
          ),
        );
      }
    });
  }

  void _compareSelected(List<Map<String, dynamic>> sessions) {
    final selected = sessions
        .where((session) => _selectedIds.contains(_id(session)))
        .toList();

    if (selected.length != 2) return;

    selected.sort((a, b) {
      final first = DateTime.tryParse(a['createdAt'].toString());
      final second = DateTime.tryParse(b['createdAt'].toString());
      return (first ?? DateTime(2000))
          .compareTo(second ?? DateTime(2000));
    });

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Photo comparison'),
        content: SizedBox(
          width: 500,
          child: Row(
            children: selected.map((session) {
              final path = session['imagePath']?.toString() ?? '';
              final exists = path.isNotEmpty && File(path).existsSync();

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _formatDate(session['createdAt']?.toString()),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 160,
                        child: exists
                            ? Image.file(File(path), fit: BoxFit.contain)
                            : const Icon(Icons.image_not_supported),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        session['concern']?.toString() ?? 'Observation',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showReport(List<Map<String, dynamic>> sessions) {
    final buffer = StringBuffer()
      ..writeln('MEDVAULT AI - INJURY OBSERVATION REPORT')
      ..writeln('Generated: ${_formatDate(DateTime.now().toIso8601String())}')
      ..writeln('Total observations: ${sessions.length}')
      ..writeln('')
      ..writeln('PERSONAL OBSERVATION RECORD')
      ..writeln('This report contains user-recorded information only.')
      ..writeln('It is not a medical diagnosis or healing assessment.')
      ..writeln('');

    for (var index = 0; index < sessions.length; index++) {
      final session = sessions[index];
      buffer
        ..writeln('Observation ${index + 1}')
        ..writeln('Date: ${_formatDate(session['createdAt']?.toString())}')
        ..writeln('Concern: ${session['concern'] ?? 'Other concern'}')
        ..writeln('Notes: ${session['notes'] ?? 'No written observations.'}')
        ..writeln('');
    }

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Observation report'),
        content: SizedBox(
          width: 500,
          child: SingleChildScrollView(
            child: SelectableText(buffer.toString()),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteSession(Map<String, dynamic> session) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this entry?'),
        content: const Text(
          'This will delete the saved photo and observations from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    try {
      await InjuryMonitorStorage.instance.deleteSession(
        uid: uid,
        sessionId: _id(session),
      );

      if (!mounted) return;

      setState(() {
        _selectedIds.remove(_id(session));
        _loadHistory();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('History entry deleted.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to delete this entry.')),
      );
    }
  }

  String _formatDate(String? value) {
    final date = DateTime.tryParse(value ?? '')?.toLocal();
    if (date == null) return 'Date unavailable';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';

    return '$day/$month/$year • $hour:$minute $period';
  }

  void _showDetails(Map<String, dynamic> session) {
    final imagePath = session['imagePath']?.toString();
    final imageExists = imagePath != null &&
        imagePath.isNotEmpty &&
        File(imagePath).existsSync();

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Observation details'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (imageExists)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(
                    File(imagePath),
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              const SizedBox(height: 12),
              Text(
                session['concern']?.toString() ?? 'Other concern',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(_formatDate(session['createdAt']?.toString())),
              const SizedBox(height: 12),
              Text(
                (session['notes']?.toString().isNotEmpty ?? false)
                    ? session['notes'].toString()
                    : 'No written observations.',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FBFA),
      appBar: AppBar(
        title: const Text(
          'Injury History',
          style: TextStyle(
            color: Color(0xFF173E3B),
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Generate observation report',
            onPressed: () async {
              final sessions = await _historyFuture;
              if (!mounted) return;
              if (!context.mounted) return;
              if (sessions.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('No observations to report.')),
                );
                return;
              }
              _showReport(sessions);
            },
            icon: const Icon(Icons.description_outlined),
          ),
        ],
        backgroundColor: const Color(0xFFEAF8F5),
        foregroundColor: const Color(0xFF173E3B),
        elevation: 0,
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _historyFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load your injury history.'),
            );
          }

          final sessions = snapshot.data ?? [];

          if (sessions.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.photo_library_outlined,
                      size: 62,
                      color: Color(0xFF15988B),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'No saved observations yet',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF173E3B),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Your saved photos and notes will appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54),
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.add_a_photo_outlined),
                      label: const Text('Add observation'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF15988B),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              setState(() {
                _selectedIds.clear();
                _loadHistory();
              });
              await _historyFuture;
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  color: const Color(0xFFEAF8F5),
                  elevation: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${sessions.length} saved observation(s)',
                          style: const TextStyle(
                            color: Color(0xFF173E3B),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Select two entries to compare their photos.',
                          style: TextStyle(fontSize: 12),
                        ),
                        if (_selectedIds.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Text('${_selectedIds.length}/2 selected'),
                              const Spacer(),
                              TextButton(
                                onPressed: () => setState(_selectedIds.clear),
                                child: const Text('Clear'),
                              ),
                              FilledButton(
                                onPressed: _selectedIds.length == 2
                                    ? () => _compareSelected(sessions)
                                    : null,
                                child: const Text('Compare'),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                ...sessions.map((session) {
                  final imagePath = session['imagePath']?.toString();
                  final hasImage = imagePath != null &&
                      imagePath.isNotEmpty &&
                      File(imagePath).existsSync();
                  final selected = _selectedIds.contains(_id(session));

                  return Card(
                    color: Colors.white,
                    elevation: 1,
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: selected
                            ? const Color(0xFF15988B)
                            : const Color(0xFFE2EFEC),
                        width: selected ? 2 : 1,
                      ),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => _showDetails(session),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: SizedBox(
                                width: 76,
                                height: 76,
                                child: hasImage
                                    ? Image.file(
                                        File(imagePath),
                                        fit: BoxFit.cover,
                                      )
                                    : const ColoredBox(
                                        color: Color(0xFFEAF8F5),
                                        child: Icon(
                                          Icons.notes_rounded,
                                          size: 32,
                                          color: Color(0xFF15988B),
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    session['concern']?.toString() ??
                                        'Other concern',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF173E3B),
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    _formatDate(
                                      session['createdAt']?.toString(),
                                    ),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.black54,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    (session['notes']?.toString().isNotEmpty ??
                                            false)
                                        ? session['notes'].toString()
                                        : 'No written observations',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Checkbox(
                                  value: selected,
                                  activeColor: const Color(0xFF15988B),
                                  onChanged: (_) => _toggleSelection(session),
                                ),
                                IconButton(
                                  tooltip: 'Delete entry',
                                  onPressed: () => _deleteSession(session),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: Colors.redAccent,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          );
        },
      ),
    );
  }
}



