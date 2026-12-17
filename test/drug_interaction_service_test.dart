import 'package:flutter_test/flutter_test.dart';
import 'package:medvault_ai/features/services/drug_checker/drug_interaction_service.dart';

void main() {
  final service = DrugInteractionService.instance;

  group('DrugInteractionService', () {
    test('empty list produces no pairs', () async {
      final results = await service.checkMedicines([]);
      expect(results, isEmpty);
    });

    test('one medicine produces no pairs', () async {
      final results = await service.checkMedicines(['Paracetamol']);
      expect(results, isEmpty);
    });

    test('two medicines produce one unverified pair', () async {
      final results = await service.checkMedicines([
        'Medicine A',
        'Medicine B',
      ]);

      expect(results, hasLength(1));
      expect(results.first.risk, InteractionRisk.unverified);
    });

    test('three medicines produce three pairs', () async {
      final results = await service.checkMedicines([
        'Medicine A',
        'Medicine B',
        'Medicine C',
      ]);

      expect(results, hasLength(3));
    });

    test('duplicate names are ignored case-insensitively', () async {
      final results = await service.checkMedicines([
        'Paracetamol',
        'paracetamol',
        'PARACETAMOL',
        'Medicine B',
      ]);

      expect(results, hasLength(1));
    });

    test('empty medicine names are ignored', () async {
      final results = await service.checkMedicines([
        '',
        '   ',
        'Medicine A',
        'Medicine B',
      ]);

      expect(results, hasLength(1));
    });
  });
}
