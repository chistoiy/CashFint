import 'package:flutter/material.dart';

class AccountBook {
  final String id;
  final String name;
  final String iconName;
  final int color;
  final String? description;
  final bool isDefault;
  final bool isEncrypted;
  final String? encryptedPassword;
  final int sortOrder;
  final bool isHidden;
  final DateTime createdAt;
  final DateTime updatedAt;

  const AccountBook({
    required this.id,
    required this.name,
    required this.iconName,
    required this.color,
    this.description,
    this.isDefault = false,
    this.isEncrypted = false,
    this.encryptedPassword,
    this.sortOrder = 0,
    this.isHidden = false,
    required this.createdAt,
    required this.updatedAt,
  });

  AccountBook copyWith({
    String? id,
    String? name,
    String? iconName,
    int? color,
    String? description,
    bool? isDefault,
    bool? isEncrypted,
    String? encryptedPassword,
    int? sortOrder,
    bool? isHidden,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AccountBook(
      id: id ?? this.id,
      name: name ?? this.name,
      iconName: iconName ?? this.iconName,
      color: color ?? this.color,
      description: description ?? this.description,
      isDefault: isDefault ?? this.isDefault,
      isEncrypted: isEncrypted ?? this.isEncrypted,
      encryptedPassword: encryptedPassword ?? this.encryptedPassword,
      sortOrder: sortOrder ?? this.sortOrder,
      isHidden: isHidden ?? this.isHidden,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'iconName': iconName,
      'color': color,
      'description': description,
      'isDefault': isDefault ? 1 : 0,
      'isEncrypted': isEncrypted ? 1 : 0,
      'encryptedPassword': encryptedPassword,
      'sortOrder': sortOrder,
      'isHidden': isHidden ? 1 : 0,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory AccountBook.fromMap(Map<String, dynamic> map) {
    return AccountBook(
      id: map['id'] as String,
      name: map['name'] as String,
      iconName: map['iconName'] as String,
      color: map['color'] as int,
      description: map['description'] as String?,
      isDefault: (map['isDefault'] as int?) == 1,
      isEncrypted: (map['isEncrypted'] as int?) == 1,
      encryptedPassword: map['encryptedPassword'] as String?,
      sortOrder: map['sortOrder'] as int? ?? 0,
      isHidden: (map['isHidden'] as int?) == 1,
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }

  Color get colorValue => Color(color);

  IconData get icon {
    final iconMap = {
      'book': Icons.book,
      'person': Icons.person,
      'family_restroom': Icons.family_restroom,
      'flight': Icons.flight,
      'work': Icons.work,
      'school': Icons.school,
      'shopping_bag': Icons.shopping_bag,
      'restaurant': Icons.restaurant,
      'directions_car': Icons.directions_car,
      'home': Icons.home,
      'pets': Icons.pets,
      'sports_soccer': Icons.sports_soccer,
      'celebration': Icons.celebration,
      'card_giftcard': Icons.card_giftcard,
      'savings': Icons.savings,
    };
    return iconMap[iconName] ?? Icons.book;
  }
}
