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

class StructuredMedicalParameter {
  final String testName;
  final double value;
  final String unit;
  final String? referenceRange;
  final bool? isAbnormal;
  final bool needsVerification;
  final String originalLine;

  const StructuredMedicalParameter({
    required this.testName,
    required this.value,
    required this.unit,
    this.referenceRange,
    this.isAbnormal,
    required this.needsVerification,
    required this.originalLine,
  });

  Map<String, dynamic> toJson() => {
        'testName': testName,
        'value': value,
        'unit': unit,
        'referenceRange': referenceRange,
        'isAbnormal': isAbnormal,
        'needsVerification': needsVerification,
        'originalLine': originalLine,
      };

  factory StructuredMedicalParameter.fromJson(Map<String, dynamic> json) =>
      StructuredMedicalParameter(
        testName: json['testName'] ?? '',
        value: (json['value'] as num?)?.toDouble() ?? 0.0,
        unit: json['unit'] ?? '',
        referenceRange: json['referenceRange'],
        isAbnormal: json['isAbnormal'],
        needsVerification: json['needsVerification'] ?? false,
        originalLine: json['originalLine'] ?? '',
      );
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

  static List<StructuredMedicalParameter> extractStructuredParameters({
    required String text,
  }) {
    if (text.trim().isEmpty) return [];

    final parameters = <StructuredMedicalParameter>[];
    final lines = text.split(RegExp(r'[\r\n]+'));

    for (final line in lines) {
      final normalized = line.trim().replaceAll(',', '.');
      if (normalized.isEmpty) continue;

      final param = _parseStructuredLine(normalized);
      if (param != null) {
        parameters.add(param);
      }
    }

    return parameters;
  }

  static StructuredMedicalParameter? _parseStructuredLine(String line) {
    // Check for Hb
    if (!RegExp(r'\b(?:hba1c|a1c)\b', caseSensitive: false).hasMatch(line)) {
      final hbLabel = RegExp(
        r'\b(?:haemoglobin|hemoglobin|hb)\b',
        caseSensitive: false,
      );
      if (hbLabel.hasMatch(line)) {
        final hasUnit = RegExp(r'g\s*/?\s*d[l1]', caseSensitive: false).hasMatch(line);
        if (!hasUnit) return null; // Never assume a unit
        final pattern = RegExp(
          r'\b(?:haemoglobin|hemoglobin|hb)\b\s*[|:=\-]?\s*(\d+(?:\.\d+)?)\s*[|]?\s*(g\s*/?\s*d[l1])\b',
          caseSensitive: false,
        );
        final match = pattern.firstMatch(line);
        if (match != null) {
          final val = double.tryParse(match.group(1) ?? '');
          if (val != null && val > 0) {
            final range = _extractExplicitRange(line);
            final abnormal = _evaluateAbnormal(val, range);
            return StructuredMedicalParameter(
              testName: 'Hemoglobin (Hb)',
              value: val,
              unit: 'g/dL',
              referenceRange: range,
              isAbnormal: range != null ? abnormal : null,
              needsVerification: range == null || abnormal == null,
              originalLine: line,
            );
          }
        }
      }
    }

    // Check for HbA1c
    final hba1cPattern = RegExp(
      r'\b(?:hba1c|a1c)\b\s*[|:=\-]?\s*(\d+(?:\.\d+)?)\s*[|]?\s*%',
      caseSensitive: false,
    );
    final hba1cMatch = hba1cPattern.firstMatch(line);
    if (hba1cMatch != null) {
      final val = double.tryParse(hba1cMatch.group(1) ?? '');
      if (val != null && val > 0) {
        final range = _extractExplicitRange(line);
        final abnormal = _evaluateAbnormal(val, range);
        return StructuredMedicalParameter(
          testName: 'HbA1c',
          value: val,
          unit: '%',
          referenceRange: range,
          isAbnormal: range != null ? abnormal : null,
          needsVerification: range == null || abnormal == null,
          originalLine: line,
        );
      }
    }

    // Check for Cholesterol
    final cholLabel = RegExp(
      r'\b(?:total\s+cholesterol|cholesterol\s+total)\b',
      caseSensitive: false,
    );
    if (cholLabel.hasMatch(line)) {
      final isMg = RegExp(r'mg\s*/?\s*d[l1]', caseSensitive: false).hasMatch(line);
      final isMmol = RegExp(r'mmol\s*/?\s*l', caseSensitive: false).hasMatch(line);
      if (!isMg && !isMmol) return null; // Never assume a cholesterol unit
      final unit = isMg ? 'mg/dL' : 'mmol/L';
      final pattern = RegExp(
        r'\b(?:total\s+cholesterol|cholesterol\s+total)\b\s*[|:=\-]?\s*(\d+(?:\.\d+)?)\b',
        caseSensitive: false,
      );
      final match = pattern.firstMatch(line);
      if (match != null) {
        final val = double.tryParse(match.group(1) ?? '');
        if (val != null && val > 0) {
          final range = _extractExplicitRange(line);
          final abnormal = _evaluateAbnormal(val, range);
          return StructuredMedicalParameter(
            testName: 'Total Cholesterol',
            value: val,
            unit: unit,
            referenceRange: range,
            isAbnormal: range != null ? abnormal : null,
            needsVerification: range == null || abnormal == null,
            originalLine: line,
          );
        }
      }
    }

    return null;
  }

  static String? _extractExplicitRange(String line) {
    final rangeRegex = RegExp(
      r'(?:range|ref[erence]*\.?)\s*[:\-]?\s*([\[\(]?\s*\d+(?:\.\d+)?\s*(?:[\-\–to]+\s*\d+(?:\.\d+)?)?\s*[\]\)]?)',
      caseSensitive: false,
    );
    final match = rangeRegex.firstMatch(line);
    if (match != null) {
      return match.group(1)?.trim();
    }
    final parenRegex = RegExp(r'\(\s*(\d+(?:\.\d+)?\s*[\-\–to]+\s*\d+(?:\.\d+)?)\s*\)');
    final parenMatch = parenRegex.firstMatch(line);
    if (parenMatch != null) {
      return parenMatch.group(1)?.trim();
    }
    return null;
  }

  static bool? _evaluateAbnormal(double value, String? rangeStr) {
    if (rangeStr == null || rangeStr.isEmpty) return null;
    final clean = rangeStr.replaceAll(RegExp(r'[\[\]\(\)]'), '');
    final parts = clean.split(RegExp(r'[\-\–to]+'));
    if (parts.length == 2) {
      final min = double.tryParse(parts[0].trim());
      final max = double.tryParse(parts[1].trim());
      if (min != null && max != null) {
        return value < min || value > max;
      }
    }
    return null;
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
