import 'package:flutter_test/flutter_test.dart';
import 'package:medvault_ai/core/ai/kb/medvault_medical_kb.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('MedVaultMedicalKB searches English queries', () async {
    final kb = await MedVaultMedicalKB.load();
    final ans = kb.search('What is MRI?');
    expect(ans, isNotNull);
    expect(ans, contains('Magnetic Resonance Imaging'));
  });

  test('MedVaultMedicalKB supports Roman Urdu', () async {
    final kb = await MedVaultMedicalKB.load();
    final ans = kb.search('MRI kya hai?', language: 'roman_urdu');
    expect(ans, isNotNull);
    expect(ans, contains('imaging procedure'));
  });

  test('MedVaultMedicalKB supports Urdu script', () async {
    final kb = await MedVaultMedicalKB.load();
    final ans = kb.search('بلڈ پریشر کیا ہے؟', language: 'urdu');
    expect(ans, isNotNull);
    expect(ans, contains('بلڈ پریشر'));
  });

  test('MedVaultMedicalKB rejects unrelated queries', () async {
    final kb = await MedVaultMedicalKB.load();
    final unrelated = kb.search('random unknown query abcxyz');
    expect(unrelated, isNull);
  });
}
