class BackupRecord {
  final String id;
  final String filePath;
  final String fileName;
  final int fileSize;
  final bool isEncrypted;
  final DateTime createdAt;
  final DateTime? expiresAt;

  const BackupRecord({
    required this.id,
    required this.filePath,
    required this.fileName,
    required this.fileSize,
    this.isEncrypted = false,
    required this.createdAt,
    this.expiresAt,
  });

  BackupRecord copyWith({
    String? id,
    String? filePath,
    String? fileName,
    int? fileSize,
    bool? isEncrypted,
    DateTime? createdAt,
    DateTime? expiresAt,
  }) {
    return BackupRecord(
      id: id ?? this.id,
      filePath: filePath ?? this.filePath,
      fileName: fileName ?? this.fileName,
      fileSize: fileSize ?? this.fileSize,
      isEncrypted: isEncrypted ?? this.isEncrypted,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'filePath': filePath,
      'fileName': fileName,
      'fileSize': fileSize,
      'isEncrypted': isEncrypted ? 1 : 0,
      'createdAt': createdAt.toIso8601String(),
      'expiresAt': expiresAt?.toIso8601String(),
    };
  }

  factory BackupRecord.fromMap(Map<String, dynamic> map) {
    return BackupRecord(
      id: map['id'] as String,
      filePath: map['filePath'] as String,
      fileName: map['fileName'] as String,
      fileSize: map['fileSize'] as int,
      isEncrypted: (map['isEncrypted'] as int?) == 1,
      createdAt: DateTime.parse(map['createdAt'] as String),
      expiresAt: map['expiresAt'] != null
          ? DateTime.parse(map['expiresAt'] as String)
          : null,
    );
  }

  String get formattedFileSize {
    if (fileSize < 1024) {
      return '$fileSize B';
    } else if (fileSize < 1024 * 1024) {
      return '${(fileSize / 1024).toStringAsFixed(2)} KB';
    } else {
      return '${(fileSize / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
  }
}
