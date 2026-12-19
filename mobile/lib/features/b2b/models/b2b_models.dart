enum BulkRecurrence {
  once('once'),
  daily('daily'),
  weekly('weekly');

  const BulkRecurrence(this.wire);
  final String wire;
}

class B2bEmployee {
  const B2bEmployee({
    required this.id,
    required this.name,
    required this.email,
    required this.monthlyBudgetUzs,
    required this.isActive,
  });

  final int id;
  final String name;
  final String email;
  final int monthlyBudgetUzs;
  final bool isActive;

  B2bEmployee copyWith({
    String? name,
    String? email,
    int? monthlyBudgetUzs,
    bool? isActive,
  }) {
    return B2bEmployee(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      monthlyBudgetUzs: monthlyBudgetUzs ?? this.monthlyBudgetUzs,
      isActive: isActive ?? this.isActive,
    );
  }
}

class BulkSchedule {
  const BulkSchedule({
    required this.id,
    required this.kitchenName,
    required this.itemName,
    required this.quantity,
    required this.unitPriceUzs,
    required this.deliveryDate,
    required this.recurrence,
    required this.status,
  });

  final String id;
  final String kitchenName;
  final String itemName;
  final int quantity;
  final int unitPriceUzs;
  final DateTime deliveryDate;
  final BulkRecurrence recurrence;
  final String status;

  int get totalUzs => quantity * unitPriceUzs;
}

class OrgSummary {
  const OrgSummary({
    required this.name,
    required this.seatsUsed,
    required this.seatsTotal,
    required this.budgetPerMemberUzs,
  });

  final String name;
  final int seatsUsed;
  final int seatsTotal;
  final int budgetPerMemberUzs;

  int get monthlyBudgetTotalUzs {
    return seatsUsed * budgetPerMemberUzs;
  }
}
