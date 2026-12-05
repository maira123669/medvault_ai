
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class ChatMessage {
  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({
    required this.id,
    required this.text,
    required this.isUser,
    required this.timestamp,
  });
}

class AIService {
  // Android Emulator -> Windows computer hosting the Python API.
  // For a physical phone, replace this with your computer's LAN IP.
  static const String baseUrl = 'http://10.0.2.2:8765';

  static const Duration requestTimeout = Duration(seconds: 30);

  Future<String> askAI(
      String userPrompt, {
        String? reportContext,
      }) async {
    final cleanPrompt = userPrompt.trim();

    if (cleanPrompt.isEmpty) {
      return 'Please type a question to get started.';
    }

    try {
      final uri = Uri.parse('$baseUrl/chat');

      final response = await http
          .post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'message': cleanPrompt,
        }),
      )
          .timeout(requestTimeout);

      if (response.statusCode != 200) {
        throw Exception(
          'MedVault API returned status ${response.statusCode}.',
        );
      }

      final Map<String, dynamic> data =
      jsonDecode(response.body) as Map<String, dynamic>;

      final String answer =
      (data['answer'] ?? '').toString().trim();

      if (answer.isEmpty) {
        throw Exception('The V5.5 engine returned an empty answer.');
      }

      final bool accepted = data['accepted'] == true;

      debugPrint(
        'MedVault V5.5 | accepted: $accepted '
            '| score: ${data['score']} '
            '| margin: ${data['margin']}',
      );

      String finalAnswer = answer;

      // The current V5.5 engine does not yet analyze uploaded
      // report contents. Be transparent when report context exists.
      if (reportContext != null && reportContext.trim().isNotEmpty) {
        finalAnswer +=
        '\n\nNote: Your uploaded report content is not yet '
            'being analyzed by the V5.5 engine. This response '
            'is based on its trained knowledge, not your specific report.';
      }

      return finalAnswer;
    } catch (error, stackTrace) {
      debugPrint('MedVault V5.5 API error: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (error.toString().contains('TimeoutException')) {
        return 'MedVault AI is taking too long to respond. '
            'Please check that the V5.5 server is running and try again.';
      }

      return 'Unable to connect to the MedVault V5.5 engine. '
          'Please check that the Python API is running on your computer '
          'and try again.';
    }
  }
}
