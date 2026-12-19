enum CanonicalDishStatus {
  active('active'),
  pending('pending'),
  archived('archived');

  const CanonicalDishStatus(this.wire);
  final String wire;
}

class CanonicalDish {
  const CanonicalDish({
    required this.id,
    required this.nameUz,
    required this.aliases,
    required this.category,
    required this.prepMinutes,
    required this.kcalPer100g,
    required this.proteinPer100g,
    required this.fatPer100g,
    required this.carbsPer100g,
    required this.fiberPer100g,
    required this.allergens,
    required this.tags,
    required this.priceUzs,
    required this.portionUnit,
    required this.portionGrams,
    required this.verifiedByDietitian,
    required this.status,
  });

  final int id;
  final String nameUz;
  final List<String> aliases;
  final String category;
  final int prepMinutes;
  final double kcalPer100g;
  final double proteinPer100g;
  final double fatPer100g;
  final double carbsPer100g;
  final double fiberPer100g;
  final List<String> allergens;
  final List<String> tags;
  final int priceUzs;
  final String portionUnit;
  final double portionGrams;
  final bool verifiedByDietitian;
  final CanonicalDishStatus status;

  CanonicalDish copyWith({
    String? nameUz,
    List<String>? aliases,
    String? category,
    int? prepMinutes,
    double? kcalPer100g,
    double? proteinPer100g,
    double? fatPer100g,
    double? carbsPer100g,
    double? fiberPer100g,
    List<String>? allergens,
    List<String>? tags,
    int? priceUzs,
    String? portionUnit,
    double? portionGrams,
    bool? verifiedByDietitian,
    CanonicalDishStatus? status,
  }) {
    return CanonicalDish(
      id: id,
      nameUz: nameUz ?? this.nameUz,
      aliases: aliases ?? this.aliases,
      category: category ?? this.category,
      prepMinutes: prepMinutes ?? this.prepMinutes,
      kcalPer100g: kcalPer100g ?? this.kcalPer100g,
      proteinPer100g: proteinPer100g ?? this.proteinPer100g,
      fatPer100g: fatPer100g ?? this.fatPer100g,
      carbsPer100g: carbsPer100g ?? this.carbsPer100g,
      fiberPer100g: fiberPer100g ?? this.fiberPer100g,
      allergens: allergens ?? this.allergens,
      tags: tags ?? this.tags,
      priceUzs: priceUzs ?? this.priceUzs,
      portionUnit: portionUnit ?? this.portionUnit,
      portionGrams: portionGrams ?? this.portionGrams,
      verifiedByDietitian:
          verifiedByDietitian ?? this.verifiedByDietitian,
      status: status ?? this.status,
    );
  }
}

enum PartnerStatus {
  active('active'),
  pending('pending'),
  suspended('suspended');

  const PartnerStatus(this.wire);
  final String wire;
}

class AdminPartner {
  const AdminPartner({
    required this.id,
    required this.nameUz,
    required this.addressUz,
    required this.rating,
    required this.commissionBps,
    required this.status,
  });

  final int id;
  final String nameUz;
  final String addressUz;
  final double rating;
  final int commissionBps;
  final PartnerStatus status;

  AdminPartner copyWith({
    int? commissionBps,
    PartnerStatus? status,
  }) {
    return AdminPartner(
      id: id,
      nameUz: nameUz,
      addressUz: addressUz,
      rating: rating,
      commissionBps: commissionBps ?? this.commissionBps,
      status: status ?? this.status,
    );
  }
}

class AdminInvite {
  const AdminInvite({
    required this.code,
    required this.maxUses,
    required this.usedCount,
    required this.city,
    required this.isActive,
  });

  final String code;
  final int maxUses;
  final int usedCount;
  final String city;
  final bool isActive;

  AdminInvite copyWith({bool? isActive}) {
    return AdminInvite(
      code: code,
      maxUses: maxUses,
      usedCount: usedCount,
      city: city,
      isActive: isActive ?? this.isActive,
    );
  }
}

class AdminSettings {
  const AdminSettings({
    required this.premiumPriceUzs,
    required this.commissionBps,
    required this.pilotGateEnabled,
  });

  final int premiumPriceUzs;
  final int commissionBps;
  final bool pilotGateEnabled;

  AdminSettings copyWith({
    int? premiumPriceUzs,
    int? commissionBps,
    bool? pilotGateEnabled,
  }) {
    return AdminSettings(
      premiumPriceUzs: premiumPriceUzs ?? this.premiumPriceUzs,
      commissionBps: commissionBps ?? this.commissionBps,
      pilotGateEnabled: pilotGateEnabled ?? this.pilotGateEnabled,
    );
  }
}

class RetentionRow {
  const RetentionRow({required this.label, required this.percent});

  final String label;
  final int percent;
}

class AdminMetrics {
  const AdminMetrics({
    required this.registeredUsers,
    required this.mau,
    required this.activePremium,
    required this.subscriptionsRevenueUzs,
    required this.commissionRevenueUzs,
    required this.b2bRevenueUzs,
    required this.consultationsRevenueUzs,
    required this.completedOrders,
    required this.gmvUzs,
    required this.planAdherencePercent,
    required this.photoCorrectionPercent,
    required this.portionAccuracyPercent,
    required this.retention,
    required this.subscriptionsCount,
    required this.consultationsCount,
    required this.b2bAccounts,
  });

  final int registeredUsers;
  final int mau;
  final int activePremium;
  final int subscriptionsRevenueUzs;
  final int commissionRevenueUzs;
  final int b2bRevenueUzs;
  final int consultationsRevenueUzs;
  final int completedOrders;
  final int gmvUzs;
  final int planAdherencePercent;
  final int photoCorrectionPercent;
  final int portionAccuracyPercent;
  final List<RetentionRow> retention;
  final int subscriptionsCount;
  final int consultationsCount;
  final int b2bAccounts;

  int get mrrUzs =>
      subscriptionsRevenueUzs +
      commissionRevenueUzs +
      b2bRevenueUzs +
      consultationsRevenueUzs;

  int get avgOrderValueUzs =>
      completedOrders == 0 ? 0 : gmvUzs ~/ completedOrders;
}
