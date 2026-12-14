import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../ai/kb/medvault_medical_kb.dart';
import '../ai/v55/medvault_v55_engine.dart';

enum AiMode { automatic, online, offline }

class ChatMessage {
  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final String? imagePath;

  ChatMessage({
    required this.id,
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.imagePath,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    'isUser': isUser,
    'timestamp': timestamp.toIso8601String(),
    'imagePath': imagePath,
  };

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
    id: json['id'] ?? '',
    text: json['text'] ?? '',
    isUser: json['isUser'] ?? false,
    timestamp: DateTime.tryParse(json['timestamp'] ?? '') ?? DateTime.now(),
    imagePath: json['imagePath'],
  );
}

class AIService {
  static final Future<String> _modelJson = rootBundle.loadString('assets/ai/medvault_v55.json');

  // Optional Qwen backend running on your laptop over local Wi-Fi LAN.
  static const String _backendUrl = 'http://192.168.1.2:8000/chat';

  // Prevent the app from waiting indefinitely for Qwen.
  static const Duration _onlineTimeout = Duration(seconds: 25);

  static const Map<String, List<String>> _labAliases = {
    'Hemoglobin': ['hemoglobin', 'haemoglobin', 'hb'],
    'Platelet Count': ['platelet count', 'platelets'],
    'Total Leukocyte Count': [
      'total leukocyte count',
      'total leucocyte count',
      'tlc',
      'wbc',
    ],
    'Fasting Blood Sugar': [
      'fasting blood sugar',
      'blood sugar',
      'glucose',
      'fbs',
    ],
    'Total Cholesterol': ['total cholesterol', 'cholesterol total'],
    'HDL Cholesterol': ['hdl cholesterol', 'hdl'],
    'LDL Cholesterol': ['ldl cholesterol', 'ldl'],
    'Triglycerides': ['triglycerides', 'triglyceride'],
  };

  /// Backward-compatible askAI method supporting explicit AiMode routing:
  /// - AiMode.automatic: Tries online FastAPI/Ollama backend first; falls back to report context, MedVault Medical KB, and V5.5 engine on failure/timeout.
  /// - AiMode.online: Forces cloud API query to laptop FastAPI/Ollama backend.
  /// - AiMode.offline: Forces report context, MedVault Medical KB, and V5.5 engine without network requests.
  Future<String> askAI(
    String userPrompt, {
    String? reportContext,
    AiMode mode = AiMode.automatic,
  }) async {
    final cleanPrompt = userPrompt.trim();

    if (cleanPrompt.isEmpty) {
      return 'Please type a question to get started.';
    }

    try {
      if (mode == AiMode.online) {
        final onlineReply = await _tryOnlineAI(
          cleanPrompt,
          reportContext: reportContext,
        );
        if (onlineReply != null) {
          return onlineReply;
        }
        return 'MedVault AI Online Mode could not reach the backend server (`_backendUrl`). Please check your network connection.';
      }

      if (mode == AiMode.offline) {
        return await _executeOfflineFallback(cleanPrompt, reportContext);
      }

      // Automatic mode (default)
      final onlineReply = await _tryOnlineAI(
        cleanPrompt,
        reportContext: reportContext,
      );

      if (onlineReply != null) {
        debugPrint('MedVault AI: Qwen online response received.');
        return onlineReply;
      }

      debugPrint('MedVault AI: Qwen unavailable. Using offline fallback.');
      return await _executeOfflineFallback(cleanPrompt, reportContext);
    } catch (error, stackTrace) {
      debugPrint('MedVault AI error: $error');
      debugPrintStack(stackTrace: stackTrace);

      return 'MedVault AI could not process your request. '
          'Please check your connection and try again.';
    }
  }

  Future<String> _executeOfflineFallback(
    String cleanPrompt,
    String? reportContext,
  ) async {
    // 1. Preserve report-context priority: if a medical report is attached, process its context before general KB answers.
    if (reportContext != null && reportContext.trim().isNotEmpty) {
      return _answerFromReport(cleanPrompt, reportContext);
    }

    // Detect language and search the Medical KB before loading V5.5.
    final lang = MedVaultV55Engine.detectLanguage(cleanPrompt);

    debugPrint('MedVault AI | Detected language: $lang');

    try {
      final kb = await MedVaultMedicalKB.load();
      final kbAnswer = kb.search(cleanPrompt, language: lang);

      if (kbAnswer != null) {
        debugPrint('MedVault Medical KB match found ($lang).');
        return kbAnswer;
      }
    } catch (e, stackTrace) {
      debugPrint('MedVault Medical KB search error: $e');
      debugPrintStack(stackTrace: stackTrace);
    }

    // Load the larger engine only when the KB has no matching topic.
    // Run V5.5 processing away from the Flutter UI isolate.
    final result = await compute<Map<String, String>, Map<String, dynamic>>(
      medVaultV55BackgroundAsk,
      {
        'modelJson': await _modelJson,
        'input': cleanPrompt,
      },
    );

    debugPrint(
      'MedVault V5.5 LOCAL | '
      'accepted: ${result['accepted']} | '
      'score: ${result['score']} | '
      'margin: ${result['margin']}',
    );

    return result['answer'] as String;
  }

  /// Attempts to get an answer from the optional Qwen backend.
  ///
  /// Returns null if the backend is unavailable, times out,
  /// returns an invalid response, or produces an empty answer.
  Future<String?> _tryOnlineAI(String prompt, {String? reportContext}) async {
    try {
      final body = <String, dynamic>{'message': prompt, 'language': 'auto'};

      if (reportContext != null && reportContext.trim().isNotEmpty) {
        body['report_context'] = reportContext;
      }

      final response = await http
          .post(
            Uri.parse(_backendUrl),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(_onlineTimeout);

      if (response.statusCode != 200) {
        debugPrint('MedVault Qwen HTTP status: ${response.statusCode}');
        return null;
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map) {
        return null;
      }

      final reply = decoded['reply'];

      if (reply is! String || reply.trim().isEmpty) {
        return null;
      }

      return reply.trim();
    } on TimeoutException {
      debugPrint('MedVault Qwen request timed out.');
      return null;
    } on SocketException {
      debugPrint('MedVault Qwen server is not reachable.');
      return null;
    } on http.ClientException {
      debugPrint('MedVault Qwen connection failed.');
      return null;
    } on FormatException {
      debugPrint('MedVault Qwen returned invalid JSON.');
      return null;
    } catch (error) {
      debugPrint('MedVault Qwen unavailable: $error');
      return null;
    }
  }

  String _answerFromReport(String question, String reportContext) {
    const startMarker = '<REPORT_OCR_TEXT>';
    const endMarker = '</REPORT_OCR_TEXT>';

    final start = reportContext.indexOf(startMarker);
    final end = reportContext.indexOf(endMarker);

    if (start == -1 || end == -1 || end <= start) {
      return 'I could not read the OCR text attached to this report. '
          'Please check the report details.';
    }

    final reportText = reportContext
        .substring(start + startMarker.length, end)
        .trim();

    if (reportText.isEmpty ||
        reportText == 'No OCR text is available for this report.') {
      return 'This report does not have extracted OCR text yet. '
          'Please check the original document or upload it again.';
    }

    final normalizedQuestion = question.toLowerCase().trim();

    final isOverviewRequest =
        normalizedQuestion.contains('explain this medical report') ||
        normalizedQuestion.contains('understand this medical report') ||
        normalizedQuestion.contains('summarize this report') ||
        normalizedQuestion.contains('summary of this report');

    if (isOverviewRequest) {
      final overviewLines = reportText
          .split(RegExp(r'\r?\n'))
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList();

      final keyRows = overviewLines
          .where(
            (line) => _labAliases.values.any(
              (aliases) =>
                  aliases.any((alias) => _lineContainsAlias(line, alias)),
            ),
          )
          .take(8)
          .toList();

      final findings = keyRows.isEmpty
          ? (reportText.length > 3000
                ? '${reportText.substring(0, 3000)}\n[Preview shortened]'
                : reportText)
          : keyRows.join('\n');

      final lowerQuestion = question.toLowerCase();

      if (lowerQuestion.contains('roman urdu mein jawab')) {
        return 'Report ka khulasa:\n\n'
            'OCR se ${overviewLines.length} text lines mili hain.\n\n'
            'Aham laboratory findings:\n$findings\n\n'
            'Yeh OCR par mabni maloomat hai. Har value, unit aur reference range '
            'ko asal report se verify karein. Yeh diagnosis nahi hai.';
      }

      if (lowerQuestion.contains('urdu mein jawab')) {
        return 'Ã˜Â±Ã™Â¾Ã™Ë†Ã˜Â±Ã™Â¹ ÃšÂ©Ã˜Â§ Ã˜Â®Ã™â€žÃ˜Â§Ã˜ÂµÃ›Â:\n\n'
            'OCR Ã˜Â³Ã›â€™ ${overviewLines.length} Ã™â€¦Ã˜ÂªÃ™â€ Ã›Å’ Ã˜Â³Ã˜Â·Ã˜Â±Ã›Å’ÃšÂº Ã˜Â­Ã˜Â§Ã˜ÂµÃ™â€ž Ã›ÂÃ™Ë†Ã˜Â¦Ã›Å’ Ã›ÂÃ›Å’ÃšÂºÃ›â€\n\n'
            'Ã˜Â§Ã›ÂÃ™â€¦ Ã™â€žÃ›Å’Ã˜Â¨Ã˜Â§Ã˜Â±Ã™Â¹Ã˜Â±Ã›Å’ Ã™â€¦Ã˜Â¹Ã™â€žÃ™Ë†Ã™â€¦Ã˜Â§Ã˜Âª:\n$findings\n\n'
            'Ã›Å’Ã›Â Ã™â€¦Ã˜Â¹Ã™â€žÃ™Ë†Ã™â€¦Ã˜Â§Ã˜Âª OCR Ã™Â¾Ã˜Â± Ã™â€¦Ã˜Â¨Ã™â€ Ã›Å’ Ã›ÂÃ›Å’ÃšÂºÃ›â€ Ã›ÂÃ˜Â± Ã™â€ Ã˜ÂªÃ›Å’Ã˜Â¬Ã›â€™Ã˜Å’ Ã›Å’Ã™Ë†Ã™â€ Ã™Â¹ Ã˜Â§Ã™Ë†Ã˜Â± Ã˜Â±Ã›Å’Ã™ÂÃ˜Â±Ã™â€ Ã˜Â³ Ã˜Â±Ã›Å’Ã™â€ Ã˜Â¬ '
            'ÃšÂ©Ã™Ë† Ã˜Â§Ã˜ÂµÃ™â€ž Ã˜Â±Ã™Â¾Ã™Ë†Ã˜Â±Ã™Â¹ Ã˜Â³Ã›â€™ Ã˜Â¶Ã˜Â±Ã™Ë†Ã˜Â± Ã™â€¦Ã™â€žÃ˜Â§Ã˜Â¦Ã›Å’ÃšÂºÃ›â€ Ã›Å’Ã›Â Ã˜ÂªÃ˜Â´Ã˜Â®Ã›Å’Ã˜Âµ Ã™â€ Ã›ÂÃ›Å’ÃšÂº Ã›ÂÃ›â€™Ã›â€';
      }

      return 'Medical Report Overview\n\n'
          'The OCR extracted ${overviewLines.length} non-empty text lines.\n\n'
          'Important laboratory findings:\n$findings\n\n'
          'These are OCR-based findings, not verified medical interpretations. '
          'Check every result, unit and reference range against the original report. '
          'This summary is educational and is not a diagnosis.';
    }

    final lines = reportText
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    // First try to identify an exact laboratory test.
    final requestedTest = _findRequestedTest(normalizedQuestion);

    if (requestedTest != null) {
      return _answerSpecificLabTest(requestedTest, lines, normalizedQuestion);
    }

    // Fallback for other questions about report text.
    return _answerGenericReportQuestion(normalizedQuestion, lines);
  }

  String? _findRequestedTest(String question) {
    for (final entry in _labAliases.entries) {
      for (final alias in entry.value) {
        if (_containsAlias(question, alias)) {
          return entry.key;
        }
      }
    }

    return null;
  }

  bool _containsAlias(String text, String alias) {
    if (alias.length <= 3) {
      return RegExp(
        '\\b${RegExp.escape(alias)}\\b',
        caseSensitive: false,
      ).hasMatch(text);
    }

    return text.contains(alias);
  }

  bool _lineContainsAlias(String line, String alias) {
    return _containsAlias(line.toLowerCase(), alias.toLowerCase());
  }

  String _answerSpecificLabTest(
    String testName,
    List<String> lines,
    String question,
  ) {
    final lowerQuestion = question.toLowerCase();
    final isRomanUrdu = lowerQuestion.contains('roman urdu mein jawab');
    final isUrdu = !isRomanUrdu && lowerQuestion.contains('urdu mein jawab');

    final aliases = _labAliases[testName]!;

    final matchingRows = <String>[];

    for (final line in lines) {
      final columns = line.split('|').map((value) => value.trim()).toList();

      final testColumn = columns.indexWhere(
        (column) => aliases.any((alias) => _lineContainsAlias(column, alias)),
      );

      if (testColumn == -1) continue;

      String? possibleResult;

      for (var i = testColumn + 1; i < columns.length; i++) {
        final candidate = columns[i];

        final numbers = RegExp(r'[-+]?\d+(?:[.,]\d+)?')
            .allMatches(candidate)
            .toList();

        if (numbers.isEmpty) continue;

        final isRange = RegExp(r'\d\s*[-Ã¢â‚¬â€œÃ¢â‚¬â€]\s*\d').hasMatch(candidate);

        if (isRange) continue;

        possibleResult = candidate;
        break;
      }

      if (possibleResult != null) {
        if (isRomanUrdu) {
          matchingRows.add(
            'Mumkin result: $possibleResult\n'
            'Mukammal OCR row: $line',
          );
        } else if (isUrdu) {
          matchingRows.add(
            'Ã™â€¦Ã™â€¦ÃšÂ©Ã™â€ Ã›Â Ã™â€ Ã˜ÂªÃ›Å’Ã˜Â¬Ã›Â: $possibleResult\n'
            'OCR ÃšÂ©Ã›Å’ Ã™â€¦ÃšÂ©Ã™â€¦Ã™â€ž Ã˜Â³Ã˜Â·Ã˜Â±: $line',
          );
        } else {
          matchingRows.add(
            'Possible result: $possibleResult\n'
            'Complete OCR row: $line',
          );
        }
      } else {
        if (isRomanUrdu) {
          matchingRows.add(
            'Test mil gaya, lekin isi row mein numerical result wazeh nahi mila:\n$line',
          );
        } else if (isUrdu) {
          matchingRows.add(
            'Ã™Â¹Ã›Å’Ã˜Â³Ã™Â¹ Ã™â€¦Ã™â€ž ÃšÂ¯Ã›Å’Ã˜Â§Ã˜Å’ Ã™â€žÃ›Å’ÃšÂ©Ã™â€  Ã˜Â§Ã˜Â³Ã›Å’ Ã˜Â³Ã˜Â·Ã˜Â± Ã™â€¦Ã›Å’ÃšÂº Ã˜Â¹Ã˜Â¯Ã˜Â¯Ã›Å’ Ã™â€ Ã˜ÂªÃ›Å’Ã˜Â¬Ã›â€™ ÃšÂ©Ã›Å’ Ã™Ë†Ã˜Â§Ã˜Â¶Ã˜Â­ Ã˜Â´Ã™â€ Ã˜Â§Ã˜Â®Ã˜Âª Ã™â€ Ã›ÂÃ›Å’ÃšÂº Ã›ÂÃ™Ë† Ã˜Â³ÃšÂ©Ã›Å’:\n$line',
          );
        } else {
          matchingRows.add(
            'Test found, but no numerical result was confidently identified in the same visual row:\n$line',
          );
        }
      }
    }

    if (matchingRows.isEmpty) {
      if (isRomanUrdu) {
        return '"$testName" report mein nahi mila. Bara-e-karam asal report check karein.';
      }
      if (isUrdu) {
        return '"$testName" Ã™â€ ÃšÂ©Ã˜Â§Ã™â€žÃ›Å’ ÃšÂ¯Ã˜Â¦Ã›Å’ Ã˜Â±Ã™Â¾Ã™Ë†Ã˜Â±Ã™Â¹ Ã™â€¦Ã›Å’ÃšÂº Ã™â€ Ã›ÂÃ›Å’ÃšÂº Ã™â€¦Ã™â€žÃ˜Â§Ã›â€ Ã˜Â¨Ã˜Â±Ã˜Â§Ã›ÂÃ™Â ÃšÂ©Ã˜Â±Ã™â€¦ Ã˜Â§Ã˜ÂµÃ™â€ž Ã˜Â±Ã™Â¾Ã™Ë†Ã˜Â±Ã™Â¹ Ãšâ€ Ã›Å’ÃšÂ© ÃšÂ©Ã˜Â±Ã›Å’ÃšÂºÃ›â€';
      }
      return 'I could not find "$testName" in the extracted report. Please check the original document.';
    }

    final findings = matchingRows.take(3).join('\n\n');

    if (isRomanUrdu) {
      return '**$testName ke liye OCR findings:**\n\n'
          '$findings\n\n'
          '**Zaroori:** Mumkin result OCR column matching par mabni hai, medically verified nahi. Result, unit aur reference range asal report se milayein. Yeh diagnosis nahi hai.';
    }

    if (isUrdu) {
      return '**$testName ÃšÂ©Ã›â€™ Ã™â€žÃ›Å’Ã›â€™ OCR Ã˜Â³Ã›â€™ Ã˜Â­Ã˜Â§Ã˜ÂµÃ™â€ž Ã˜Â´Ã˜Â¯Ã›Â Ã™â€¦Ã˜Â¹Ã™â€žÃ™Ë†Ã™â€¦Ã˜Â§Ã˜Âª:**\n\n'
          '$findings\n\n'
          '**Ã˜Â§Ã›ÂÃ™â€¦ Ã™Ë†Ã˜Â¶Ã˜Â§Ã˜Â­Ã˜Âª:** Ã™â€¦Ã™â€¦ÃšÂ©Ã™â€ Ã›Â Ã™â€ Ã˜ÂªÃ›Å’Ã˜Â¬Ã›Â OCR ÃšÂ©Ã˜Â§Ã™â€žÃ™â€¦ ÃšÂ©Ã›Å’ Ã˜Â´Ã™â€ Ã˜Â§Ã˜Â®Ã˜Âª Ã™Â¾Ã˜Â± Ã™â€¦Ã˜Â¨Ã™â€ Ã›Å’ Ã›ÂÃ›â€™Ã˜Å’ Ã˜Â·Ã˜Â¨Ã›Å’ Ã˜Â·Ã™Ë†Ã˜Â± Ã™Â¾Ã˜Â± Ã˜ÂªÃ˜ÂµÃ˜Â¯Ã›Å’Ã™â€š Ã˜Â´Ã˜Â¯Ã›Â Ã™â€ Ã›ÂÃ›Å’ÃšÂºÃ›â€ Ã™â€ Ã˜ÂªÃ›Å’Ã˜Â¬Ã›ÂÃ˜Å’ Ã›Å’Ã™Ë†Ã™â€ Ã™Â¹ Ã˜Â§Ã™Ë†Ã˜Â± Ã˜Â±Ã›Å’Ã™ÂÃ˜Â±Ã™â€ Ã˜Â³ Ã˜Â±Ã›Å’Ã™â€ Ã˜Â¬ Ã˜Â§Ã˜ÂµÃ™â€ž Ã˜Â±Ã™Â¾Ã™Ë†Ã˜Â±Ã™Â¹ Ã˜Â³Ã›â€™ Ã™â€¦Ã™â€žÃ˜Â§Ã˜Â¦Ã›Å’ÃšÂºÃ›â€ Ã›Å’Ã›Â Ã˜ÂªÃ˜Â´Ã˜Â®Ã›Å’Ã˜Âµ Ã™â€ Ã›ÂÃ›Å’ÃšÂº Ã›ÂÃ›â€™Ã›â€';
    }

    return '**OCR findings for $testName:**\n\n'
        '$findings\n\n'
        '**Please verify:** The possible result is an OCR-based column match, not a medically verified value. Check the original report for the result, unit and reference range. This is not a diagnosis.';
  }

  String _answerGenericReportQuestion(String question, List<String> lines) {
    final lowerQuestion = question.toLowerCase();
    final isRomanUrdu = lowerQuestion.contains('roman urdu mein jawab');
    final isUrdu = !isRomanUrdu && lowerQuestion.contains('urdu mein jawab');
    const stopWords = {
      'the',
      'and',
      'for',
      'with',
      'what',
      'where',
      'when',
      'which',
      'does',
      'this',
      'that',
      'from',
      'have',
      'has',
      'are',
      'was',
      'were',
      'how',
      'can',
      'you',
      'your',
      'about',
      'please',
      'tell',
      'show',
      'explain',
      'report',
      'find',
      'give',
      'me',
      'my',
      'is',
      'in',
      'of',
      'to',
      'a',
      'an',
      'value',
      'result',
      'results',
      'number',
    };

    final searchQuestion = question
        .replaceAll(
          RegExp(r'roman urdu mein jawab.*', caseSensitive: false),
          '',
        )
        .replaceAll(RegExp(r'urdu mein jawab.*', caseSensitive: false), '')
        .replaceAll(
          RegExp(
            r'please respond in simple english only',
            caseSensitive: false,
          ),
          '',
        )
        .trim();

    final questionTerms = RegExp(r'[\p{L}\p{N}]+', unicode: true)
        .allMatches(searchQuestion)
        .map((match) => match.group(0)!)
        .where((word) => word.length >= 2 && !stopWords.contains(word))
        .toSet();

    if (questionTerms.isEmpty) {
      if (isRomanUrdu) {
        return 'Bara-e-karam report mein kisi khaas test, value, unit ya alfaaz ke bare mein poochein.';
      }
      if (isUrdu) {
        return 'Ã˜Â¨Ã˜Â±Ã˜Â§Ã›ÂÃ™Â ÃšÂ©Ã˜Â±Ã™â€¦ Ã˜Â±Ã™Â¾Ã™Ë†Ã˜Â±Ã™Â¹ Ã™â€¦Ã›Å’ÃšÂº ÃšÂ©Ã˜Â³Ã›Å’ Ã™â€¦Ã˜Â®Ã˜ÂµÃ™Ë†Ã˜Âµ Ã™Â¹Ã›Å’Ã˜Â³Ã™Â¹Ã˜Å’ Ã™â€šÃ˜Â¯Ã˜Â±Ã˜Å’ Ã›Å’Ã™Ë†Ã™â€ Ã™Â¹ Ã›Å’Ã˜Â§ Ã˜Â¹Ã˜Â¨Ã˜Â§Ã˜Â±Ã˜Âª ÃšÂ©Ã›â€™ Ã˜Â¨Ã˜Â§Ã˜Â±Ã›â€™ Ã™â€¦Ã›Å’ÃšÂº Ã˜Â³Ã™Ë†Ã˜Â§Ã™â€ž ÃšÂ©Ã˜Â±Ã›Å’ÃšÂºÃ›â€';
      }
      return 'Please ask about a specific test name, value, unit, or phrase in your report.';
    }

    final matchedIndexes = <int>[];

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].toLowerCase();

      if (questionTerms.any((term) => line.contains(term))) {
        matchedIndexes.add(i);
      }
    }

    if (matchedIndexes.isEmpty) {
      if (isRomanUrdu) {
        return 'Report mein mutaliqa alfaaz nahi mile. Report mein likhe hue bilkul wohi alfaaz istemal karke dobara poochein.';
      }
      if (isUrdu) {
        return 'Ã˜Â±Ã™Â¾Ã™Ë†Ã˜Â±Ã™Â¹ Ã™â€¦Ã›Å’ÃšÂº Ã™â€¦Ã˜ÂªÃ˜Â¹Ã™â€žÃ™â€šÃ›Â Ã˜Â¹Ã˜Â¨Ã˜Â§Ã˜Â±Ã˜Âª Ã™â€ Ã›ÂÃ›Å’ÃšÂº Ã™â€¦Ã™â€žÃ›Å’Ã›â€ Ã˜Â¯Ã™Ë†Ã˜Â¨Ã˜Â§Ã˜Â±Ã›Â Ã˜Â³Ã™Ë†Ã˜Â§Ã™â€ž ÃšÂ©Ã˜Â±Ã˜ÂªÃ›â€™ Ã™Ë†Ã™â€šÃ˜Âª Ã˜Â±Ã™Â¾Ã™Ë†Ã˜Â±Ã™Â¹ Ã™â€¦Ã›Å’ÃšÂº Ã˜Â¯Ã˜Â±Ã˜Â¬ Ã˜Â§Ã˜ÂµÃ™â€ž Ã˜Â§Ã™â€žÃ™ÂÃ˜Â§Ã˜Â¸ Ã˜Â§Ã˜Â³Ã˜ÂªÃ˜Â¹Ã™â€¦Ã˜Â§Ã™â€ž ÃšÂ©Ã˜Â±Ã›Å’ÃšÂºÃ›â€';
      }
      return 'I could not find a clear matching phrase in your report. Try using the exact wording printed in the document.';
    }

    final selectedIndexes = <int>{};

    for (final index in matchedIndexes.take(5)) {
      selectedIndexes.add(index);

      if (index > 0) {
        selectedIndexes.add(index - 1);
      }

      if (index + 1 < lines.length) {
        selectedIndexes.add(index + 1);
      }
    }

    final excerpts = selectedIndexes.toList()..sort();

    final result = excerpts.map((index) => lines[index]).join('\n');

    final safeResult = result.length > 2500
        ? '${result.substring(0, 2500)}\n[Excerpt shortened]'
        : result;

    if (isRomanUrdu) {
      return '**Aap ki report mein milne wala matn:**\n\n'
          '$safeResult\n\n'
          '**Ahm:** Yeh OCR se nikali gayi lines hain, verified medical interpretation nahi. Durusti ke liye asal report check karein. Yeh diagnosis nahi hai.';
    }

    if (isUrdu) {
      return '**Ã˜Â¢Ã™Â¾ ÃšÂ©Ã›Å’ Ã˜Â±Ã™Â¾Ã™Ë†Ã˜Â±Ã™Â¹ Ã™â€¦Ã›Å’ÃšÂº Ã™â€¦Ã™â€žÃ™â€ Ã›â€™ Ã™Ë†Ã˜Â§Ã™â€žÃ›Å’ Ã˜Â¹Ã˜Â¨Ã˜Â§Ã˜Â±Ã˜Âª:**\n\n'
          '$safeResult\n\n'
          '**Ã˜Â§Ã›ÂÃ™â€¦:** Ã›Å’Ã›Â OCR Ã˜Â³Ã›â€™ Ã˜Â­Ã˜Â§Ã˜ÂµÃ™â€ž Ã˜Â´Ã˜Â¯Ã›Â Ã˜Â³Ã˜Â·Ã˜Â±Ã›Å’ÃšÂº Ã›ÂÃ›Å’ÃšÂºÃ˜Å’ Ã˜ÂªÃ˜ÂµÃ˜Â¯Ã›Å’Ã™â€š Ã˜Â´Ã˜Â¯Ã›Â Ã˜Â·Ã˜Â¨Ã›Å’ Ã˜ÂªÃ˜Â´Ã˜Â±Ã›Å’Ã˜Â­ Ã™â€ Ã›ÂÃ›Å’ÃšÂºÃ›â€ Ã˜Â¯Ã˜Â±Ã˜Â³Ã˜ÂªÃšÂ¯Ã›Å’ ÃšÂ©Ã›â€™ Ã™â€žÃ›Å’Ã›â€™ Ã˜Â§Ã˜ÂµÃ™â€ž Ã˜Â±Ã™Â¾Ã™Ë†Ã˜Â±Ã™Â¹ Ãšâ€ Ã›Å’ÃšÂ© ÃšÂ©Ã˜Â±Ã›Å’ÃšÂºÃ›â€ Ã›Å’Ã›Â Ã˜ÂªÃ˜Â´Ã˜Â®Ã›Å’Ã˜Âµ Ã™â€ Ã›ÂÃ›Å’ÃšÂº Ã›ÂÃ›â€™Ã›â€';
    }

    return '**Matching text found in your report:**\n\n'
        '$safeResult\n\n'
        '**Important:** These are OCR-extracted lines, not a verified medical interpretation. Check the original report for accuracy. This is not a diagnosis.';
  }
}
