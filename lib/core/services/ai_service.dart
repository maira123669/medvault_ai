import 'package:flutter/foundation.dart';
import '../ai/v55/medvault_v55_engine.dart';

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
  static final Future<MedVaultV55Engine> _engine =
      MedVaultV55Engine.load();

  Future<String> askAI(
    String userPrompt, {
    String? reportContext,
  }) async {
    final cleanPrompt = userPrompt.trim();

    if (cleanPrompt.isEmpty) {
      return 'Please type a question to get started.';
    }

    try {
      final engine = await _engine;
      final result = engine.ask(cleanPrompt);

      debugPrint(
        'MedVault V5.5 LOCAL | '
        'accepted: ${result.accepted} | '
        'score: ${result.score} | '
        'margin: ${result.margin}',
      );

      var finalAnswer = result.answer;

      if (reportContext != null &&
          reportContext.trim().isNotEmpty) {
        finalAnswer +=
            '\n\nNote: Your uploaded report content is not yet '
            'being analyzed by the V5.5 engine. This response '
            'is based on its trained knowledge, not your '
            'specific report.';
      }

      return finalAnswer;
    } catch (error, stackTrace) {
      debugPrint('MedVault V5.5 local engine error: $error');
      debugPrintStack(stackTrace: stackTrace);

      return 'MedVault AI could not load its local knowledge engine. '
          'Please restart the app and try again.';
    }
  }
}