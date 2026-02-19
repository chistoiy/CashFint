class OperationLog {
  final String id;
  final OperationType type;
  final String description;
  final bool isSuccess;
  final String? errorMessage;
  final DateTime createdAt;

  const OperationLog({
    required this.id,
    required this.type,
    required this.description,
    this.isSuccess = true,
    this.errorMessage,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.index,
      'description': description,
      'isSuccess': isSuccess ? 1 : 0,
      'errorMessage': errorMessage,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory OperationLog.fromMap(Map<String, dynamic> map) {
    return OperationLog(
      id: map['id'] as String,
      type: OperationType.values[map['type'] as int],
      description: map['description'] as String,
      isSuccess: (map['isSuccess'] as int?) == 1,
      errorMessage: map['errorMessage'] as String?,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }
}

enum OperationType {
  addRecord,
  editRecord,
  deleteRecord,
  restoreRecord,
  addCategory,
  editCategory,
  deleteCategory,
  addTag,
  editTag,
  deleteTag,
  addTemplate,
  editTemplate,
  deleteTemplate,
  addBudget,
  editBudget,
  deleteBudget,
  backup,
  restore,
  import,
  export,
  clearData,
  settingsChange,
}
