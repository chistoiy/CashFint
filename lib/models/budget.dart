class Budget {
  final String id;
  final BudgetType budgetType;
  final double amount;
  final String? categoryId;
  final int year;
  final int? month;
  final double alertThreshold1;
  final double alertThreshold2;
  final bool isEnabled;
  final bool carryOverEnabled;
  final bool blockOnExceed;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Budget({
    required this.id,
    required this.budgetType,
    required this.amount,
    this.categoryId,
    required this.year,
    this.month,
    this.alertThreshold1 = 0.8,
    this.alertThreshold2 = 1.0,
    this.isEnabled = true,
    this.carryOverEnabled = false,
    this.blockOnExceed = false,
    required this.createdAt,
    required this.updatedAt,
  });

  Budget copyWith({
    String? id,
    BudgetType? budgetType,
    double? amount,
    String? categoryId,
    int? year,
    int? month,
    double? alertThreshold1,
    double? alertThreshold2,
    bool? isEnabled,
    bool? carryOverEnabled,
    bool? blockOnExceed,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Budget(
      id: id ?? this.id,
      budgetType: budgetType ?? this.budgetType,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      year: year ?? this.year,
      month: month ?? this.month,
      alertThreshold1: alertThreshold1 ?? this.alertThreshold1,
      alertThreshold2: alertThreshold2 ?? this.alertThreshold2,
      isEnabled: isEnabled ?? this.isEnabled,
      carryOverEnabled: carryOverEnabled ?? this.carryOverEnabled,
      blockOnExceed: blockOnExceed ?? this.blockOnExceed,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'budgetType': budgetType.index,
      'amount': amount,
      'categoryId': categoryId,
      'year': year,
      'month': month,
      'alertThreshold1': alertThreshold1,
      'alertThreshold2': alertThreshold2,
      'isEnabled': isEnabled ? 1 : 0,
      'carryOverEnabled': carryOverEnabled ? 1 : 0,
      'blockOnExceed': blockOnExceed ? 1 : 0,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Budget.fromMap(Map<String, dynamic> map) {
    return Budget(
      id: map['id'] as String,
      budgetType: BudgetType.values[map['budgetType'] as int],
      amount: map['amount'] as double,
      categoryId: map['categoryId'] as String?,
      year: map['year'] as int,
      month: map['month'] as int?,
      alertThreshold1: (map['alertThreshold1'] as double?) ?? 0.8,
      alertThreshold2: (map['alertThreshold2'] as double?) ?? 1.0,
      isEnabled: (map['isEnabled'] as int?) == 1,
      carryOverEnabled: (map['carryOverEnabled'] as int?) == 1,
      blockOnExceed: (map['blockOnExceed'] as int?) == 1,
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }
}

enum BudgetType { monthly, yearly, categoryMonthly }
