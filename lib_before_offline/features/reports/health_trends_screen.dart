import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/services/preferences_service.dart';
import 'medical_values_service.dart';

class HealthTrendsScreen extends StatelessWidget {
  const HealthTrendsScreen({super.key});

  DateTime? _readDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Date unavailable';
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  List<MedicalValue> _extractValues(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
  ) {
    final values = <MedicalValue>[];

    for (final document in documents) {
      final data = document.data();
      final text = (data['extractedText'] ?? '').toString().trim();

      if (text.isEmpty) continue;

      final reportDate = _readDate(data['createdAt']);

      values.addAll(
        MedicalValuesService.extractFromReport(
          text: text,
          reportId: (data['reportId'] ?? document.id).toString(),
          reportName: (data['fileName'] ?? 'Medical report').toString(),
          reportDate: reportDate,
        ),
      );
    }

    values.sort((a, b) {
      final first = a.reportDate ?? DateTime(1900);
      final second = b.reportDate ?? DateTime(1900);
      return first.compareTo(second);
    });

    return values;
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final prefs = PreferencesService.instance;
    final lang = prefs.language;

    return Directionality(
      textDirection: prefs.textDirection,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: Theme.of(context).cardColor,
          foregroundColor: Theme.of(context).colorScheme.onSurface,
          elevation: 0,
          title: Text(
            AppStrings.get(lang, 'health_trends'),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19),
          ),
        ),
        body: user == null
            ? Center(
                child: Text(
                  'Please sign in to view your trends.',
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                ),
              )
            : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(user.uid)
                    .collection('reports')
                    .orderBy('createdAt')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.teal),
                    );
                  }

                  if (snapshot.hasError) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Unable to load health trends. Please try again.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }

                  final documents = snapshot.data?.docs ?? [];
                  final values = _extractValues(documents);

                  if (values.isEmpty) {
                    return _emptyState(context);
                  }

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
                    children: [
                      _introCard(context),
                      const SizedBox(height: 18),
                      _buildMarkerSection(
                        context,
                        'Haemoglobin (Hb)',
                        'g/dL',
                        values.where((v) => v.marker == 'Hb').toList(),
                      ),
                      _buildMarkerSection(
                        context,
                        'HbA1c',
                        '%',
                        values.where((v) => v.marker == 'HbA1c').toList(),
                      ),
                      _buildCholesterolSections(context, values),
                      const SizedBox(height: 14),
                      _disclaimer(context),
                    ],
                  );
                },
              ),
      ),
    );
  }

  Widget _introCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.insights_rounded, color: AppColors.teal, size: 30),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your health history',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Readings extracted from your saved medical reports.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMarkerSection(
    BuildContext context,
    String title,
    String unit,
    List<MedicalValue> values,
  ) {
    return _sectionCard(context, title, unit, values);
  }

  Widget _buildCholesterolSections(BuildContext context, List<MedicalValue> values) {
    final mgValues = values
        .where((v) => v.marker == 'Total Cholesterol' && v.unit == 'mg/dL')
        .toList();

    final mmolValues = values
        .where((v) => v.marker == 'Total Cholesterol' && v.unit == 'mmol/L')
        .toList();

    return Column(
      children: [
        _sectionCard(context, 'Total Cholesterol', 'mg/dL', mgValues),
        _sectionCard(context, 'Total Cholesterol', 'mmol/L', mmolValues),
      ],
    );
  }

  Widget _sectionCard(BuildContext context, String title, String unit, List<MedicalValue> values) {
    final latest = values.isEmpty ? null : values.last;
    final previous = values.length < 2 ? null : values[values.length - 2];

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Unit: $unit',
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 14),
          if (latest != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: AppColors.pale,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'LATEST READING',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${latest.value} ${latest.unit}',
                    style: const TextStyle(
                      color: AppColors.dark,
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '${latest.reportName} • ${_formatDate(latest.reportDate)}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 11,
                    ),
                  ),
                  if (previous != null) ...[
                    const SizedBox(height: 9),
                    Text(
                      'Change from previous: '
                      '${(latest.value - previous.value) > 0 ? '+' : ''}'
                      '${(latest.value - previous.value).toStringAsFixed(2)} $unit',
                      style: const TextStyle(
                        color: AppColors.dark,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 180,
              width: double.infinity,
              child: CustomPaint(painter: _TrendChartPainter(values)),
            ),
            const SizedBox(height: 12),
            const Divider(color: AppColors.border),
            ...values.reversed.map(
              (value) => _readingTile(
                context,
                value,
                values,
                isLatest: identical(value, latest),
              ),
            ),
          ] else
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Text(
                'No readings found in saved OCR text.',
                style: TextStyle(color: AppColors.muted, fontSize: 13),
              ),
            ),
        ],
      ),
    );
  }

  Widget _readingTile(
    BuildContext context,
    MedicalValue value,
    List<MedicalValue> allValues, {
    required bool isLatest,
  }) {
    final possibleDuplicate = allValues.any((other) {
      if (identical(other, value) || other.reportId == value.reportId) {
        return false;
      }

      final sameDate = value.reportDate == null
          ? other.reportDate == null
          : other.reportDate != null &&
                value.reportDate!.year == other.reportDate!.year &&
                value.reportDate!.month == other.reportDate!.month &&
                value.reportDate!.day == other.reportDate!.day;

      return other.marker == value.marker &&
          other.unit == value.unit &&
          other.value == value.value &&
          other.originalText == value.originalText &&
          sameDate;
    });

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 7),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isLatest ? AppColors.pale : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: isLatest ? Border.all(color: AppColors.border) : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.circle, color: AppColors.teal, size: 9),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${value.value} ${value.unit}',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (isLatest)
                      const Text(
                        'LATEST',
                        style: TextStyle(
                          color: AppColors.teal,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  value.reportName,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                Text(
                  _formatDate(value.reportDate),
                  style: const TextStyle(color: AppColors.muted, fontSize: 11),
                ),
                if (possibleDuplicate) ...[
                  const SizedBox(height: 5),
                  const Text(
                    'Possible duplicate reading — please verify the original reports.',
                    style: TextStyle(color: Color(0xFF9A6B20), fontSize: 11),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  'OCR source: ${value.originalText}',
                  style: const TextStyle(color: AppColors.muted, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _disclaimer(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        'Important: These values are automatically extracted from OCR text and may contain recognition errors. Compare every reading with its original medical report. This dashboard does not provide a diagnosis or medical advice.',
        style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 12, height: 1.5),
      ),
    );
  }

  Widget _emptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.monitor_heart_outlined,
              size: 58,
              color: AppColors.teal,
            ),
            const SizedBox(height: 18),
            Text(
              'No health readings yet',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 9),
            const Text(
              'Upload a medical report with readable OCR text containing Hb, HbA1c or total cholesterol values. Your detected readings will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrendChartPainter extends CustomPainter {
  final List<MedicalValue> values;

  _TrendChartPainter(this.values);

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    const left = 16.0;
    const right = 16.0;
    const top = 14.0;
    const bottom = 38.0;

    final chartWidth = size.width - left - right;
    final chartHeight = size.height - top - bottom;

    final numbers = values.map((v) => v.value).toList();
    final minValue = numbers.reduce((a, b) => a < b ? a : b);
    final maxValue = numbers.reduce((a, b) => a > b ? a : b);

    final range = maxValue - minValue;
    final padding = range == 0 ? maxValue * 0.1 + 1 : range * 0.2;
    final lower = minValue - padding;
    final upper = maxValue + padding;

    double xAt(int index) {
      if (values.length == 1) return left + chartWidth / 2;
      return left + chartWidth * index / (values.length - 1);
    }

    double yAt(double value) {
      return top + chartHeight * (1 - (value - lower) / (upper - lower));
    }

    final gridPaint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;

    for (var i = 0; i < 4; i++) {
      final y = top + chartHeight * i / 3;
      canvas.drawLine(
        Offset(left, y),
        Offset(size.width - right, y),
        gridPaint,
      );
    }

    final linePaint = Paint()
      ..color = AppColors.teal
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path();

    for (var i = 0; i < values.length; i++) {
      final point = Offset(xAt(i), yAt(values[i].value));
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }

    canvas.drawPath(path, linePaint);

    final dotPaint = Paint()
      ..color = AppColors.teal
      ..style = PaintingStyle.fill;

    final centerPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    for (var i = 0; i < values.length; i++) {
      final point = Offset(xAt(i), yAt(values[i].value));
      canvas.drawCircle(point, 5, dotPaint);
      canvas.drawCircle(point, 2, centerPaint);
    }

    final interval = values.length <= 5 ? 1 : (values.length / 4).ceil();

    for (var i = 0; i < values.length; i++) {
      if (i % interval != 0 && i != values.length - 1) continue;

      final date = values[i].reportDate;
      final label = date == null
          ? '--'
          : '${date.day.toString().padLeft(2, '0')}/'
                '${date.month.toString().padLeft(2, '0')}';

      final textPainter = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(color: AppColors.muted, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final x = (xAt(i) - textPainter.width / 2).clamp(
        0.0,
        size.width - textPainter.width,
      );

      textPainter.paint(
        canvas,
        Offset(x, size.height - textPainter.height - 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TrendChartPainter oldDelegate) {
    return oldDelegate.values != values;
  }
}
