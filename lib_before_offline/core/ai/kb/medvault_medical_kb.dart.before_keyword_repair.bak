import 'dart:convert';
import 'package:flutter/services.dart';

class MedVaultMedicalKB {
  MedVaultMedicalKB._(this._topics);

  final List<dynamic> _topics;
  static MedVaultMedicalKB? _instance;

  static Future<MedVaultMedicalKB> load() async {
    if (_instance != null) return _instance!;

    final raw = await rootBundle.loadString('assets/ai/medvault_medical_kb.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final topics = decoded['topics'] as List<dynamic>? ?? [];
    _instance = MedVaultMedicalKB._(topics);
    return _instance!;
  }

  String? search(String query, {String language = 'english'}) {
    final cleanQuery = query.toLowerCase().trim();
    if (cleanQuery.isEmpty) return null;

    for (final topic in _topics) {
      if (topic is! Map<String, dynamic>) continue;
      final keywords = List<String>.from(topic['keywords'] ?? []);
      final answers = Map<String, dynamic>.from(topic['answers'] ?? {});

      final matched = keywords.any((kw) {
        final kwLower = kw.toLowerCase().trim();
        if (kwLower.isEmpty) return false;

        // Use word boundary check or exact inclusion for robust matching
        if (kwLower.length <= 3) {
          final regex = RegExp(r'\b' + RegExp.escape(kwLower) + r'\b', caseSensitive: false);
          return regex.hasMatch(cleanQuery);
        }

        // For longer keywords/phrases, check if query contains the keyword as a distinct phrase or substring
        return cleanQuery.contains(kwLower);
      });

      if (matched) {
        if (language == 'urdu' && answers.containsKey('urdu')) {
          return answers['urdu'].toString();
        }
        if (language == 'roman_urdu' && answers.containsKey('roman_urdu')) {
          return answers['roman_urdu'].toString();
        }
        return answers['english']?.toString() ?? answers.values.first.toString();
      }
    }

    return null;
  }
}
