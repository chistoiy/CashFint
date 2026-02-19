import 'transaction_record.dart';

enum RecurrenceType {
  daily,
  weekly,
  monthly,
  yearly,
}

class RecurringTransaction {
  final String id;
  final String name;
  final RecordType type;
  final double amount;
  final String categoryId;
  final String? walletId;
  final String? accountBookId;
  final RecurrenceType recurrenceType;
  final int recurrenceInterval;
  final int? recurrenceDay;
  final DateTime startDate;
  final DateTime? endDate;
  final int? maxOccurrences;
  final int currentOccurrences;
  final DateTime? nextOccurrence;
  final String? note;
  final List<String> tagIds;
  final bool isEnabled;
  final DateTime createdAt;
  final DateTime updatedAt;

  const RecurringTransaction({
    required this.id,
    required this.name,
    required this.type,
    required this.amount,
    required this.categoryId,
    this.walletId,
    this.accountBookId,
    required this.recurrenceType,
    this.recurrenceInterval = 1,
    this.recurrenceDay,
    required this.startDate,
    this.endDate,
    this.maxOccurrences,
    this.currentOccurrences = 0,
    this.nextOccurrence,
    this.note,
    this.tagIds = const [],
    this.isEnabled = true,
    required this.createdAt,
    required this.updatedAt,
  });

  RecurringTransaction copyWith({
    String? id,
    String? name,
    RecordType? type,
    double? amount,
    String? categoryId,
    String? walletId,
    String? accountBookId,
    RecurrenceType? recurrenceType,
    int? recurrenceInterval,
    int? recurrenceDay,
    DateTime? startDate,
    DateTime? endDate,
    int? maxOccurrences,
    int? currentOccurrences,
    DateTime? nextOccurrence,
    String? note,
    List<String>? tagIds,
    bool? isEnabled,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return RecurringTransaction(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      walletId: walletId ?? this.walletId,
      accountBookId: accountBookId ?? this.accountBookId,
      recurrenceType: recurrenceType ?? this.recurrenceType,
      recurrenceInterval: recurrenceInterval ?? this.recurrenceInterval,
      recurrenceDay: recurrenceDay ?? this.recurrenceDay,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      maxOccurrences: maxOccurrences ?? this.maxOccurrences,
      currentOccurrences: currentOccurrences ?? this.currentOccurrences,
      nextOccurrence: nextOccurrence ?? this.nextOccurrence,
      note: note ?? this.note,
      tagIds: tagIds ?? this.tagIds,
      isEnabled: isEnabled ?? this.isEnabled,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'type': type.index,
      'amount': amount,
      'categoryId': categoryId,
      'walletId': walletId,
      'accountBookId': accountBookId,
      'recurrenceType': recurrenceType.index,
      'recurrenceInterval': recurrenceInterval,
      'recurrenceDay': recurrenceDay,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate?.toIso8601String(),
      'maxOccurrences': maxOccurrences,
      'currentOccurrences': currentOccurrences,
      'nextOccurrence': nextOccurrence?.toIso8601String(),
      'note': note,
      'tagIds': tagIds.join(','),
      'isEnabled': isEnabled ? 1 : 0,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory RecurringTransaction.fromMap(Map<String, dynamic> map) {
    return RecurringTransaction(
      id: map['id'] as String,
      name: map['name'] as String,
      type: RecordType.values[map['type'] as int],
      amount: map['amount'] as double,
      categoryId: map['categoryId'] as String,
      walletId: map['walletId'] as String?,
      accountBookId: map['accountBookId'] as String?,
      recurrenceType: RecurrenceType.values[map['recurrenceType'] as int],
      recurrenceInterval: map['recurrenceInterval'] as int? ?? 1,
      recurrenceDay: map['recurrenceDay'] as int?,
      startDate: DateTime.parse(map['startDate'] as String),
      endDate: map['endDate'] != null ? DateTime.parse(map['endDate'] as String) : null,
      maxOccurrences: map['maxOccurrences'] as int?,
      currentOccurrences: map['currentOccurrences'] as int? ?? 0,
      nextOccurrence: map['nextOccurrence'] != null ? DateTime.parse(map['nextOccurrence'] as String) : null,
      note: map['note'] as String?,
      tagIds: map['tagIds'] != null && (map['tagIds'] as String).isNotEmpty
          ? (map['tagIds'] as String).split(',')
          : [],
      isEnabled: (map['isEnabled'] as int?) == 1,
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }

  DateTime calculateNextOccurrence() {
    final base = nextOccurrence ?? startDate;
    
    switch (recurrenceType) {
      case RecurrenceType.daily:
        return base.add(Duration(days: recurrenceInterval));
      case RecurrenceType.weekly:
        return base.add(Duration(days: 7 * recurrenceInterval));
      case RecurrenceType.monthly:
        final nextMonth = DateTime(base.year, base.month + recurrenceInterval, base.day);
        return nextMonth;
      case RecurrenceType.yearly:
        return DateTime(base.year + recurrenceInterval, base.month, base.day);
    }
  }

  String get recurrenceDescription {
    final interval = recurrenceInterval > 1 ? '每${recurrenceInterval}' : '每';
    switch (recurrenceType) {
      case RecurrenceType.daily:
        return '$interval天';
      case RecurrenceType.weekly:
        return '$interval周';
      case RecurrenceType.monthly:
        return '$interval月';
      case RecurrenceType.yearly:
        return '$interval年';
    }
  }
}
