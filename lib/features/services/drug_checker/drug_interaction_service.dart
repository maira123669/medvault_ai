enum InteractionRisk {
  major,
  moderate,
  minor,
  unverified,
}

class DrugInteractionResult {
  final String firstMedicine;
  final String secondMedicine;
  final InteractionRisk risk;
  final String message;
  final String recommendation;
  final String source;

  const DrugInteractionResult({
    required this.firstMedicine,
    required this.secondMedicine,
    required this.risk,
    required this.message,
    required this.recommendation,
    required this.source,
  });
}

class DrugInteractionService {
  DrugInteractionService._();

  static final DrugInteractionService instance =
      DrugInteractionService._();

  static const String _reference =
      'No verified clinical interaction database connected';

  Future<List<DrugInteractionResult>> checkMedicines(
    List<String> medicineNames,
  ) async {
    final uniqueMedicines = <String, String>{};

    for (final rawName in medicineNames) {
      final name = rawName.trim();

      if (name.isEmpty) continue;

      uniqueMedicines.putIfAbsent(name.toLowerCase(), () => name);
    }

    final medicines = uniqueMedicines.values.toList()
      ..sort(
        (a, b) => a.toLowerCase().compareTo(b.toLowerCase()),
      );

    final results = <DrugInteractionResult>[];

    for (var i = 0; i < medicines.length; i++) {
      for (var j = i + 1; j < medicines.length; j++) {
        results.add(
          DrugInteractionResult(
            firstMedicine: medicines[i],
            secondMedicine: medicines[j],
            risk: InteractionRisk.unverified,
            message:
                'No verified clinical interaction result is available '
                'for this combination.',
            recommendation:
                'Ask a qualified pharmacist or doctor to review both '
                'medicines, including their doses and prescribed instructions.',
            source: _reference,
          ),
        );
      }
    }

    return results;
  }

  String riskLabel(InteractionRisk risk) {
    switch (risk) {
      case InteractionRisk.major:
        return 'Major warning';
      case InteractionRisk.moderate:
        return 'Moderate warning';
      case InteractionRisk.minor:
        return 'Minor warning';
      case InteractionRisk.unverified:
        return 'Not verified';
    }
  }
}
