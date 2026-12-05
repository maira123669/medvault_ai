
import 'package:flutter_test/flutter_test.dart';
import 'package:medvault_ai/core/ai/v55/medvault_v55_engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MedVaultV55Engine engine;

  setUpAll(() async {
    engine = await MedVaultV55Engine.load();
  });

  test('V5.5 model loads all original examples', () {
    expect(engine.exampleCount, 302);
    expect(engine.version, contains('5.5'));
  });

  final queries = [
    'Can AI make mistakes when reading medical reports?',
    'What is OCR used for?',
    'CBC report kya hota hai?',
    'Firebase ka maqsad kya hai?',
    'Why does AI sometimes misread a medical report?',
    'Explain database in simple English',
    'What is OCR?',
    'What is a CBC report?',
  ];

  for (final query in queries) {
    test('V5.5 responds to: $query', () {
      final result = engine.ask(query);

      expect(result.results.length, 3);
      expect(result.score.isFinite, true);
      expect(result.margin.isFinite, true);
      expect(result.answer.isNotEmpty, true);

      // Print comparison data for the Python reference.
      // These values are diagnostic, not assertions of parity yet.
      // ignore: avoid_print
      print('\nQUERY: $query');
      // ignore: avoid_print
      print('Accepted: ${result.accepted}');
      // ignore: avoid_print
      print('Score: ${result.score}');
      // ignore: avoid_print
      print('Margin: ${result.margin}');

      print('TOP RESULT FLAGS:');
      print('Intent mismatch: ${result.results.first['intent_mismatch']}');
      print('Concept mismatch: ${result.results.first['concept_mismatch']}');
      print('Query concepts: ${result.results.first['query_concepts']}');
      print('Candidate concepts: ${result.results.first['candidate_concepts']}');
      print('Coverage: ${result.results.first['coverage']}');

      for (final item in result.results) {
        // ignore: avoid_print
        print(
          'Question: ${item['question']} | '
              'Score: ${item['score']} | '
              'Word: ${item['word_score']} | '
              'Char: ${item['char_score']} | '
              'BM25: ${item['bm25_score']}',
        );
      }
    });
  }
}
