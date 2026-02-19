import 'transaction_record.dart';

class TransactionTemplate {
  final String id;
  final String name;
  final RecordType type;
  final double? amount;
  final String? categoryId;
  final List<String> tagIds;
  final String? note;
  final String? accountBookId;
  final String? walletId;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  const TransactionTemplate({
    required this.id,
    required this.name,
    required this.type,
    this.amount,
    this.categoryId,
    this.tagIds = const [],
    this.note,
    this.accountBookId,
    this.walletId,
    this.sortOrder = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  TransactionTemplate copyWith({
    String? id,
    String? name,
    RecordType? type,
    double? amount,
    String? categoryId,
    List<String>? tagIds,
    String? note,
    String? accountBookId,
    String? walletId,
    int? sortOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TransactionTemplate(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      tagIds: tagIds ?? this.tagIds,
      note: note ?? this.note,
      accountBookId: accountBookId ?? this.accountBookId,
      walletId: walletId ?? this.walletId,
      sortOrder: sortOrder ?? this.sortOrder,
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
      'tagIds': tagIds.join(','),
      'note': note,
      'accountBookId': accountBookId,
      'walletId': walletId,
      'sortOrder': sortOrder,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory TransactionTemplate.fromMap(Map<String, dynamic> map) {
    return TransactionTemplate(
      id: map['id'] as String,
      name: map['name'] as String,
      type: RecordType.values[map['type'] as int],
      amount: map['amount'] as double?,
      categoryId: map['categoryId'] as String?,
      tagIds: map['tagIds'] != null && (map['tagIds'] as String).isNotEmpty
          ? (map['tagIds'] as String).split(',')
          : [],
      note: map['note'] as String?,
      accountBookId: map['accountBookId'] as String?,
      walletId: map['walletId'] as String?,
      sortOrder: map['sortOrder'] as int? ?? 0,
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }
}
