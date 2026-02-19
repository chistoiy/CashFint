enum RecordType { income, expense, transfer }

enum RepeatType { none, daily, weekly, monthly, yearly }

class TransactionRecord {
  final String id;
  final RecordType type;
  final double amount;
  final String categoryId;
  final DateTime date;
  final String? note;
  final List<String> tagIds;
  final String? photoPath;
  final String? templateId;
  final RepeatType repeatType;
  final DateTime? repeatEndDate;
  final int? repeatCount;
  final String? repeatGroupId;
  final bool isMarked;
  final String? markNote;
  final String? accountBookId;
  final String? walletId;
  final String? toWalletId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted;
  final DateTime? deletedAt;

  const TransactionRecord({
    required this.id,
    required this.type,
    required this.amount,
    required this.categoryId,
    required this.date,
    this.note,
    this.tagIds = const [],
    this.photoPath,
    this.templateId,
    this.repeatType = RepeatType.none,
    this.repeatEndDate,
    this.repeatCount,
    this.repeatGroupId,
    this.isMarked = false,
    this.markNote,
    this.accountBookId,
    this.walletId,
    this.toWalletId,
    required this.createdAt,
    required this.updatedAt,
    this.isDeleted = false,
    this.deletedAt,
  });

  TransactionRecord copyWith({
    String? id,
    RecordType? type,
    double? amount,
    String? categoryId,
    DateTime? date,
    String? note,
    List<String>? tagIds,
    String? photoPath,
    String? templateId,
    RepeatType? repeatType,
    DateTime? repeatEndDate,
    int? repeatCount,
    String? repeatGroupId,
    bool? isMarked,
    String? markNote,
    String? accountBookId,
    String? walletId,
    String? toWalletId,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isDeleted,
    DateTime? deletedAt,
  }) {
    return TransactionRecord(
      id: id ?? this.id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      date: date ?? this.date,
      note: note ?? this.note,
      tagIds: tagIds ?? this.tagIds,
      photoPath: photoPath ?? this.photoPath,
      templateId: templateId ?? this.templateId,
      repeatType: repeatType ?? this.repeatType,
      repeatEndDate: repeatEndDate ?? this.repeatEndDate,
      repeatCount: repeatCount ?? this.repeatCount,
      repeatGroupId: repeatGroupId ?? this.repeatGroupId,
      isMarked: isMarked ?? this.isMarked,
      markNote: markNote ?? this.markNote,
      accountBookId: accountBookId ?? this.accountBookId,
      walletId: walletId ?? this.walletId,
      toWalletId: toWalletId ?? this.toWalletId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.index,
      'amount': amount,
      'categoryId': categoryId,
      'date': date.toIso8601String(),
      'note': note,
      'tagIds': tagIds.join(','),
      'photoPath': photoPath,
      'templateId': templateId,
      'repeatType': repeatType.index,
      'repeatEndDate': repeatEndDate?.toIso8601String(),
      'repeatCount': repeatCount,
      'repeatGroupId': repeatGroupId,
      'isMarked': isMarked ? 1 : 0,
      'markNote': markNote,
      'accountBookId': accountBookId,
      'walletId': walletId,
      'toWalletId': toWalletId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'isDeleted': isDeleted ? 1 : 0,
      'deletedAt': deletedAt?.toIso8601String(),
    };
  }

  factory TransactionRecord.fromMap(Map<String, dynamic> map) {
    return TransactionRecord(
      id: map['id'] as String,
      type: RecordType.values[map['type'] as int],
      amount: map['amount'] as double,
      categoryId: map['categoryId'] as String,
      date: DateTime.parse(map['date'] as String),
      note: map['note'] as String?,
      tagIds: map['tagIds'] != null && (map['tagIds'] as String).isNotEmpty
          ? (map['tagIds'] as String).split(',')
          : [],
      photoPath: map['photoPath'] as String?,
      templateId: map['templateId'] as String?,
      repeatType: RepeatType.values[map['repeatType'] as int? ?? 0],
      repeatEndDate: map['repeatEndDate'] != null
          ? DateTime.parse(map['repeatEndDate'] as String)
          : null,
      repeatCount: map['repeatCount'] as int?,
      repeatGroupId: map['repeatGroupId'] as String?,
      isMarked: (map['isMarked'] as int?) == 1,
      markNote: map['markNote'] as String?,
      accountBookId: map['accountBookId'] as String?,
      walletId: map['walletId'] as String?,
      toWalletId: map['toWalletId'] as String?,
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
      isDeleted: (map['isDeleted'] as int?) == 1,
      deletedAt: map['deletedAt'] != null
          ? DateTime.parse(map['deletedAt'] as String)
          : null,
    );
  }

  bool get isRepeat => repeatType != RepeatType.none;

  bool get hasPhoto => photoPath != null && photoPath!.isNotEmpty;

  bool get isInRecycleBin => isDeleted && deletedAt != null;

  bool get canRestoreFromRecycleBin {
    if (!isInRecycleBin) return false;
    final daysSinceDeleted = DateTime.now().difference(deletedAt!).inDays;
    return daysSinceDeleted < 7;
  }
  
  bool get isTransfer => type == RecordType.transfer;
}
