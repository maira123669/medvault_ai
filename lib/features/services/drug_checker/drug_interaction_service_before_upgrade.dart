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

  Future<List<DrugInteractionResult>> checkMedicines(
    List<String> medicineNames,
  ) async {
    final medicines = medicineNames
        .map((name) => name.trim())
        .where((name) => name.isNotEmpty)
        .toSet()
        .toList();

    final results = <DrugInteractionResult>[];

    for (var i = 0; i < medicines.length; i++) {
      for (var j = i + 1; j < medicines.length; j++) {
        results.add(
          DrugInteractionResult(
            firstMedicine: medicines[i],
            secondMedicine: medicines[j],
            risk: InteractionRisk.unverified,
            message: 'This combination has not been checked against a verified interaction reference.',
            recommendation: 'Ask a pharmacist or doctor to review this combination.',
            source: 'No verified interaction dataset connected',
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
