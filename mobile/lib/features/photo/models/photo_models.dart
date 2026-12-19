class PhotoCandidate {
  const PhotoCandidate({
    required this.nameUz,
    required this.confidence,
    required this.weightG,
    required this.kcal,
    required this.proteinG,
    required this.fatG,
    required this.carbsG,
    this.dishId,
    this.isEstimateFromDb = true,
  });

  final String nameUz;
  final double confidence;
  final double weightG;
  final double kcal;
  final double proteinG;
  final double fatG;
  final double carbsG;
  final int? dishId;
  final bool isEstimateFromDb;

  PhotoCandidate copyWith({
    String? nameUz,
    double? confidence,
    double? weightG,
    double? kcal,
    double? proteinG,
    double? fatG,
    double? carbsG,
    int? dishId,
  }) {
    return PhotoCandidate(
      nameUz: nameUz ?? this.nameUz,
      confidence: confidence ?? this.confidence,
      weightG: weightG ?? this.weightG,
      kcal: kcal ?? this.kcal,
      proteinG: proteinG ?? this.proteinG,
      fatG: fatG ?? this.fatG,
      carbsG: carbsG ?? this.carbsG,
      dishId: dishId ?? this.dishId,
      isEstimateFromDb: isEstimateFromDb,
    );
  }
}

class PhotoAddition {
  const PhotoAddition({
    required this.id,
    required this.nameUz,
    required this.kcal,
    required this.proteinG,
    required this.fatG,
    required this.carbsG,
  });

  final String id;
  final String nameUz;
  final double kcal;
  final double proteinG;
  final double fatG;
  final double carbsG;
}

class PhotoAnalysisResult {
  const PhotoAnalysisResult({
    required this.analysisId,
    required this.imagePath,
    required this.candidates,
    required this.additions,
  });

  final String analysisId;
  final String imagePath;
  final List<PhotoCandidate> candidates;
  final List<PhotoAddition> additions;
}

class PhotoCorrectionSubmission {
  const PhotoCorrectionSubmission({
    required this.analysisId,
    required this.initialCandidateName,
    required this.initialWeightG,
    required this.initialKcal,
    required this.finalCandidateName,
    required this.finalWeightG,
    required this.finalKcal,
    required this.finalProteinG,
    required this.finalFatG,
    required this.finalCarbsG,
    required this.selectedAdditionIds,
    required this.mealSlotWire,
    required this.note,
  });

  final String analysisId;
  final String initialCandidateName;
  final double initialWeightG;
  final double initialKcal;
  final String finalCandidateName;
  final double finalWeightG;
  final double finalKcal;
  final double finalProteinG;
  final double finalFatG;
  final double finalCarbsG;
  final List<String> selectedAdditionIds;
  final String mealSlotWire;
  final String note;
}
