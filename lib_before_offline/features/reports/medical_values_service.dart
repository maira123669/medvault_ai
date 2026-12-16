class MedicalValue {
  final String marker;
  final double value;
  final String unit;
  final String reportId;
  final String reportName;
  final DateTime? reportDate;
  final String originalText;

  const MedicalValue({
    required this.marker,
    required this.value,
    required this.unit,
    required this.reportId,
    required this.reportName,
    required this.reportDate,
    required this.originalText,
  });
}

class MedicalValuesService {
  static List<MedicalValue> extractFromReport({
    required String text,
    required String reportId,
    required String reportName,
    DateTime? reportDate,
  }) {
    if (text.trim().isEmpty) return [];

    final results = <MedicalValue>[];
    final lines = text.split(RegExp(r'[\r\n]+'));

    for (final line in lines) {
      final normalized = line.trim().replaceAll(',', '.');
      if (normalized.isEmpty) continue;

      _extractHb(normalized, reportId, reportName, reportDate, results);
      _extractHba1c(normalized, reportId, reportName, reportDate, results);
      _extractCholesterol(
        normalized,
        reportId,
        reportName,
        reportDate,
        results,
      );
    }

    return results;
  }

  static void _add({
    required List<MedicalValue> results,
    required String marker,
    required String unit,
    required RegExp pattern,
    required String line,
    required String reportId,
    required String reportName,
    required DateTime? reportDate,
  }) {
    final matches = pattern.allMatches(line).toList();

    // Avoid uncertain lines containing multiple candidate values.
    if (matches.length != 1) return;

    final match = matches.single;
    final raw = match.group(1);
    if (raw == null) return;

    final value = double.tryParse(raw);
    if (value == null || !value.isFinite || value <= 0) return;

    results.add(
      MedicalValue(
        marker: marker,
        value: value,
        unit: unit,
        reportId: reportId,
        reportName: reportName,
        reportDate: reportDate,
        originalText: line,
      ),
    );
  }

  static void _extractHb(
    String line,
    String id,
    String name,
    DateTime? date,
    List<MedicalValue> results,
  ) {
    if (!RegExp(r'\b(?:hba1c|a1c)\b', caseSensitive: false).hasMatch(line)) {
      final label = RegExp(
        r'\b(?:haemoglobin|hemoglobin|hb)\b',
        caseSensitive: false,
      );

      if (!label.hasMatch(line)) return;

      final pattern = RegExp(
        r'\b(?:haemoglobin|hemoglobin|hb)\b\s*[|:=\-]?\s*(\d+(?:\.\d+)?)\s*[|]?\s*(g\s*/?\s*d[l1])\b',
        caseSensitive: false,
      );

      _add(
        results: results,
        marker: 'Hb',
        unit: 'g/dL',
        pattern: pattern,
        line: line,
        reportId: id,
        reportName: name,
        reportDate: date,
      );
    }
  }

  static void _extractHba1c(
    String line,
    String id,
    String name,
    DateTime? date,
    List<MedicalValue> results,
  ) {
    final pattern = RegExp(
      r'\b(?:hba1c|a1c)\b\s*[|:=\-]?\s*(\d+(?:\.\d+)?)\s*[|]?\s*%',
      caseSensitive: false,
    );

    _add(
      results: results,
      marker: 'HbA1c',
      unit: '%',
      pattern: pattern,
      line: line,
      reportId: id,
      reportName: name,
      reportDate: date,
    );
  }

  static void _extractCholesterol(
    String line,
    String id,
    String name,
    DateTime? date,
    List<MedicalValue> results,
  ) {
    final label = RegExp(
      r'\b(?:total\s+cholesterol|cholesterol\s+total)\b',
      caseSensitive: false,
    );

    if (!label.hasMatch(line)) return;

    final mgPattern = RegExp(
      r'\b(?:total\s+cholesterol|cholesterol\s+total)\b\s*[|:=\-]?\s*(\d+(?:\.\d+)?)\s*[|]?\s*mg\s*/?\s*d[l1]\b',
      caseSensitive: false,
    );

    final mmolPattern = RegExp(
      r'\b(?:total\s+cholesterol|cholesterol\s+total)\b\s*[|:=\-]?\s*(\d+(?:\.\d+)?)\s*[|]?\s*mmol\s*/?\s*l\b',
      caseSensitive: false,
    );

    if (mgPattern.hasMatch(line)) {
      _add(
        results: results,
        marker: 'Total Cholesterol',
        unit: 'mg/dL',
        pattern: mgPattern,
        line: line,
        reportId: id,
        reportName: name,
        reportDate: date,
      );
    } else if (mmolPattern.hasMatch(line)) {
      _add(
        results: results,
        marker: 'Total Cholesterol',
        unit: 'mmol/L',
        pattern: mmolPattern,
        line: line,
        reportId: id,
        reportName: name,
        reportDate: date,
      );
    }
  }
}
