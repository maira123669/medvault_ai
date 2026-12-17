import 'package:flutter_test/flutter_test.dart';
import 'package:medvault_ai/core/ai/v55/medvault_v55_engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('V5.5 diagnostics', () async {
    final engine = await MedVaultV55Engine.load();

    print('RECORD COUNT: ${engine.exampleCount}');

    for (final q in [
      'SharedPreferences kya hai?',
      'What happens if OCR reads my report incorrectly?',
      'What is JSON?',
    ]) {
      final result = engine.ask(q);
      print('QUERY: $q');
      print('ACCEPTED: ${result.accepted}');
      print('SCORE: ${result.score}');
      print('MARGIN: ${result.margin}');
      print('TOP MATCHES: ${result.results.take(3)}');
    }
  });
}
