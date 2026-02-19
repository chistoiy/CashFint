import 'package:flutter/material.dart';

class Category {
  final String id;
  final String name;
  final int type;
  final String iconName;
  final Color color;
  final int sortOrder;
  final bool isDefault;
  final bool isHidden;
  final String? customIconPath;
  final String? accountBookId;
  final String? parentId;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Category({
    required this.id,
    required this.name,
    required this.type,
    required this.iconName,
    required this.color,
    this.sortOrder = 0,
    this.isDefault = false,
    this.isHidden = false,
    this.customIconPath,
    this.accountBookId,
    this.parentId,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isSubCategory => parentId != null;

  Category copyWith({
    String? id,
    String? name,
    int? type,
    String? iconName,
    Color? color,
    int? sortOrder,
    bool? isDefault,
    bool? isHidden,
    String? customIconPath,
    String? accountBookId,
    String? parentId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Category(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      iconName: iconName ?? this.iconName,
      color: color ?? this.color,
      sortOrder: sortOrder ?? this.sortOrder,
      isDefault: isDefault ?? this.isDefault,
      isHidden: isHidden ?? this.isHidden,
      customIconPath: customIconPath ?? this.customIconPath,
      accountBookId: accountBookId ?? this.accountBookId,
      parentId: parentId ?? this.parentId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'iconName': iconName,
      'color': color.toARGB32(),
      'sortOrder': sortOrder,
      'isDefault': isDefault ? 1 : 0,
      'isHidden': isHidden ? 1 : 0,
      'customIconPath': customIconPath,
      'accountBookId': accountBookId,
      'parentId': parentId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'] as String,
      name: map['name'] as String,
      type: map['type'] as int,
      iconName: map['iconName'] as String,
      color: Color(map['color'] as int),
      sortOrder: map['sortOrder'] as int? ?? 0,
      isDefault: (map['isDefault'] as int?) == 1,
      isHidden: (map['isHidden'] as int?) == 1,
      customIconPath: map['customIconPath'] as String?,
      accountBookId: map['accountBookId'] as String?,
      parentId: map['parentId'] as String?,
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }
}
