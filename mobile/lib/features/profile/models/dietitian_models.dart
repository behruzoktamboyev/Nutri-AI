import '../../diary/models/diary_models.dart';
import 'profile_models.dart';

class Dietitian {
  const Dietitian({
    required this.id,
    required this.nameUz,
    required this.specialtyUz,
    required this.bioUz,
    required this.priceUzs,
    required this.experienceYears,
  });

  final int id;
  final String nameUz;
  final String specialtyUz;
  final String bioUz;
  final int priceUzs;
  final int experienceYears;

  String get initials {
    final parts = nameUz
        .replaceAll('Dr.', '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
        .toUpperCase();
  }
}

enum ConsultationStatus {
  upcoming('upcoming'),
  completed('completed'),
  cancelled('cancelled');

  const ConsultationStatus(this.wire);
  final String wire;

  static ConsultationStatus fromWire(String? value) {
    return ConsultationStatus.values.firstWhere(
      (item) => item.wire == value,
      orElse: () => ConsultationStatus.upcoming,
    );
  }
}

class Consultation {
  const Consultation({
    required this.id,
    required this.userId,
    required this.clientName,
    required this.dietitianId,
    required this.dietitianName,
    required this.scheduledAt,
    required this.status,
    this.note,
  });

  final String id;
  final int userId;
  final String clientName;
  final int dietitianId;
  final String dietitianName;
  final DateTime scheduledAt;
  final ConsultationStatus status;
  final String? note;

  Consultation copyWith({ConsultationStatus? status}) {
    return Consultation(
      id: id,
      userId: userId,
      clientName: clientName,
      dietitianId: dietitianId,
      dietitianName: dietitianName,
      scheduledAt: scheduledAt,
      status: status ?? this.status,
      note: note,
    );
  }
}

class ConsentGrant {
  const ConsentGrant({
    required this.userId,
    required this.dietitianId,
    required this.dietitianName,
    required this.grantedAt,
  });

  final int userId;
  final int dietitianId;
  final String dietitianName;
  final DateTime grantedAt;
}

class PersonalPlanSummary {
  const PersonalPlanSummary({
    required this.id,
    required this.userId,
    required this.title,
    required this.daysCount,
    required this.meals,
    required this.sentAt,
  });

  final String id;
  final int userId;
  final String title;
  final int daysCount;
  final List<String> meals;
  final DateTime sentAt;
}

class DietitianClientDetail {
  const DietitianClientDetail({
    required this.userId,
    required this.fullName,
    required this.goal,
    required this.targetKcal,
    required this.targetProteinG,
    required this.targetFatG,
    required this.targetCarbsG,
    required this.currentWeightKg,
    required this.targetWeightKg,
    required this.weightHistory,
    required this.adherencePercent,
    required this.diaryEntries,
    required this.plans,
    required this.allergies,
  });

  final int userId;
  final String fullName;
  final NutritionGoal goal;
  final int targetKcal;
  final int targetProteinG;
  final int targetFatG;
  final int targetCarbsG;
  final double currentWeightKg;
  final double targetWeightKg;
  final List<WeightLog> weightHistory;
  final int adherencePercent;
  final List<FoodLogEntry> diaryEntries;
  final List<PersonalPlanSummary> plans;
  final List<String> allergies;
}
