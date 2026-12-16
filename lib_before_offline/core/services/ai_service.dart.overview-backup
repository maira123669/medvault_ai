import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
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
  static final Future<MedVaultV55Engine> _engine =
      MedVaultV55Engine.load();

  // Optional Qwen backend running on your laptop over local Wi-Fi LAN.
  static const String _backendUrl =
      'http://192.168.1.2:8000/chat';

  // Prevent the app from waiting indefinitely for Qwen.
  static const Duration _onlineTimeout =
      Duration(seconds: 25);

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
    'Total Cholesterol': [
      'total cholesterol',
      'cholesterol total',
    ],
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
        final onlineReply = await _tryOnlineAI(cleanPrompt, reportContext: reportContext);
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

  Future<String> _executeOfflineFallback(String cleanPrompt, String? reportContext) async {
    // 1. Preserve report-context priority: if a medical report is attached, process its context before general KB answers.
    if (reportContext != null && reportContext.trim().isNotEmpty) {
      return _answerFromReport(cleanPrompt, reportContext);
    }

    // Load engine first to detect response language (instance method call on engine)
    final engine = await _engine;
    final lang = engine.detectResponseLanguage(cleanPrompt);

    // 2. Check MedVault Medical KB for common educational medical topics (MRI, CT, Blood Pressure, Diabetes, etc.)
    try {
      final kb = await MedVaultMedicalKB.load();
      final kbAnswer = kb.search(cleanPrompt, language: lang);
      if (kbAnswer != null) {
        debugPrint('MedVault Medical KB match found ($lang).');
        return kbAnswer;
      }
    } catch (e) {
      debugPrint('MedVault Medical KB search error: $e');
    }

    // 3. Fallback to existing V5.5 local engine
    final result = engine.ask(cleanPrompt);

    debugPrint(
      'MedVault V5.5 LOCAL | '
      'accepted: ${result.accepted} | '
      'score: ${result.score} | '
      'margin: ${result.margin}',
    );

    return result.answer;
  }

  /// Attempts to get an answer from the optional Qwen backend.
  ///
  /// Returns null if the backend is unavailable, times out,
  /// returns an invalid response, or produces an empty answer.
  Future<String?> _tryOnlineAI(
    String prompt, {
    String? reportContext,
  }) async {
    try {
      final body = <String, dynamic>{
        'message': prompt,
        'language': 'auto',
      };

      if (reportContext != null &&
          reportContext.trim().isNotEmpty) {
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
        debugPrint(
          'MedVault Qwen HTTP status: ${response.statusCode}',
        );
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

  String _answerFromReport(
    String question,
    String reportContext,
  ) {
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
        reportText ==
            'No OCR text is available for this report.') {
      return 'This report does not have extracted OCR text yet. '
          'Please check the original document or upload it again.';
    }

    final normalizedQuestion = question.toLowerCase().trim();

    final isOverviewRequest =
        normalizedQuestion.contains(
          'explain this medical report',
        ) ||
        normalizedQuestion.contains(
          'understand this medical report',
        ) ||
        normalizedQuestion.contains(
          'summarize this report',
        ) ||
        normalizedQuestion.contains(
          'summary of this report',
        );

    if (isOverviewRequest) {
      final preview = reportText.length > 5000
          ? '${reportText.substring(0, 5000)}\n[Preview shortened]'
          : reportText;

      return 'I received the OCR text from your report.\n\n'
          '**Extracted report text:**\n\n'
          '$preview\n\n'
          'You can ask me about a particular test name or value. '
          'Please compare extracted values with your original report.';
    }

    final lines = reportText
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    // First try to identify an exact laboratory test.
    final requestedTest =
        _findRequestedTest(normalizedQuestion);

    if (requestedTest != null) {
      return _answerSpecificLabTest(
        requestedTest,
        lines,
      );
    }

    // Fallback for other questions about report text.
    return _answerGenericReportQuestion(
      normalizedQuestion,
      lines,
    );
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
    return _containsAlias(
      line.toLowerCase(),
      alias.toLowerCase(),
    );
  }

  String _answerSpecificLabTest(
    String testName,
    List<String> lines,
  ) {
    final aliases = _labAliases[testName]!;

    final matchingRows = <String>[];

    for (final line in lines) {
      final columns = line
          .split('|')
          .map((value) => value.trim())
          .toList();

      final testColumn = columns.indexWhere(
        (column) => aliases.any(
          (alias) => _lineContainsAlias(column, alias),
        ),
      );

      if (testColumn == -1) continue;

      String? possibleResult;

      for (var i = testColumn + 1;
          i < columns.length;
          i++) {
        final candidate = columns[i];

        final numbers = RegExp(
          r'[-+]?\d+(?:[.,]\d+)?',
        ).allMatches(candidate).toList();

        if (numbers.isEmpty) continue;

        final isRange = RegExp(
          r'\d\s*[-–—]\s*\d',
        ).hasMatch(candidate);

        if (isRange) continue;

        possibleResult = candidate;
        break;
      }

      if (possibleResult != null) {
        matchingRows.add(
          'Possible result: $possibleResult\n'
          'Complete OCR row: $line',
        );
      } else {
        matchingRows.add(
          'Test found, but no numerical result was confidently '
          'identified in the same visual row:\n$line',
        );
      }
    }

    if (matchingRows.isEmpty) {
      return 'I could not find "$testName" in the extracted report. '
          'Please check the original document.';
    }

    return '**OCR findings for $testName:**\n\n'
        '${matchingRows.take(3).join('\n\n')}\n\n'
        '**Please verify:** The possible result is an OCR-based '
        'column match, not a medically verified value. Check the '
        'original report for the result, unit and reference range. '
        'Do not rely on an uncertain OCR match for medical decisions.';
  }

  String _answerGenericReportQuestion(
    String question,
    List<String> lines,
  ) {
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

    final questionTerms = RegExp(
      r'[\p{L}\p{N}]+',
      unicode: true,
    )
        .allMatches(question)
        .map((match) => match.group(0)!)
        .where(
          (word) =>
              word.length >= 2 &&
              !stopWords.contains(word),
        )
        .toSet();

    if (questionTerms.isEmpty) {
      return 'Please ask about a specific test name, value, unit, '
          'or phrase in your report.';
    }

    final matchedIndexes = <int>[];

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].toLowerCase();

      if (questionTerms.any(
        (term) => line.contains(term),
      )) {
        matchedIndexes.add(i);
      }
    }

    if (matchedIndexes.isEmpty) {
      return 'I could not find a clear matching phrase in your report. '
          'Try using the exact wording printed in the document.';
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

    final result = excerpts
        .map((index) => lines[index])
        .join('\n');

    final safeResult = result.length > 2500
        ? '${result.substring(0, 2500)}\n[Excerpt shortened]'
        : result;

    return '**Matching text found in your report:**\n\n'
        '$safeResult\n\n'
        '**Important:** These are OCR-extracted lines, not a verified '
        'medical interpretation. Check the original report for accuracy.';
  }
}
