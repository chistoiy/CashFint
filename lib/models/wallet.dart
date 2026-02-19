import 'package:flutter/material.dart';

class Wallet {
  final String id;
  final String name;
  final String iconName;
  final int color;
  final double initialBalance;
  final double currentBalance;
  final String? description;
  final bool isDefault;
  final int sortOrder;
  final bool isHidden;
  final String? currency;
  final bool isEncrypted;
  final String? encryptedPassword;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Wallet({
    required this.id,
    required this.name,
    required this.iconName,
    required this.color,
    this.initialBalance = 0,
    this.currentBalance = 0,
    this.description,
    this.isDefault = false,
    this.sortOrder = 0,
    this.isHidden = false,
    this.currency = 'CNY',
    this.isEncrypted = false,
    this.encryptedPassword,
    required this.createdAt,
    required this.updatedAt,
  });

  Wallet copyWith({
    String? id,
    String? name,
    String? iconName,
    int? color,
    double? initialBalance,
    double? currentBalance,
    String? description,
    bool? isDefault,
    int? sortOrder,
    bool? isHidden,
    String? currency,
    bool? isEncrypted,
    String? encryptedPassword,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Wallet(
      id: id ?? this.id,
      name: name ?? this.name,
      iconName: iconName ?? this.iconName,
      color: color ?? this.color,
      initialBalance: initialBalance ?? this.initialBalance,
      currentBalance: currentBalance ?? this.currentBalance,
      description: description ?? this.description,
      isDefault: isDefault ?? this.isDefault,
      sortOrder: sortOrder ?? this.sortOrder,
      isHidden: isHidden ?? this.isHidden,
      currency: currency ?? this.currency,
      isEncrypted: isEncrypted ?? this.isEncrypted,
      encryptedPassword: encryptedPassword ?? this.encryptedPassword,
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
      'initialBalance': initialBalance,
      'currentBalance': currentBalance,
      'description': description,
      'isDefault': isDefault ? 1 : 0,
      'sortOrder': sortOrder,
      'isHidden': isHidden ? 1 : 0,
      'currency': currency,
      'isEncrypted': isEncrypted ? 1 : 0,
      'encryptedPassword': encryptedPassword,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Wallet.fromMap(Map<String, dynamic> map) {
    return Wallet(
      id: map['id'] as String,
      name: map['name'] as String,
      iconName: map['iconName'] as String,
      color: map['color'] as int,
      initialBalance: (map['initialBalance'] as double?) ?? 0,
      currentBalance: (map['currentBalance'] as double?) ?? 0,
      description: map['description'] as String?,
      isDefault: (map['isDefault'] as int?) == 1,
      sortOrder: map['sortOrder'] as int? ?? 0,
      isHidden: (map['isHidden'] as int?) == 1,
      currency: map['currency'] as String? ?? 'CNY',
      isEncrypted: (map['isEncrypted'] as int?) == 1,
      encryptedPassword: map['encryptedPassword'] as String?,
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }

  Color get colorValue => Color(color);

  IconData get icon {
    final iconMap = {
      'payments': Icons.payments,
      'account_balance': Icons.account_balance,
      'account_balance_wallet': Icons.account_balance_wallet,
      'credit_card': Icons.credit_card,
      'savings': Icons.savings,
      'phone_android': Icons.phone_android,
      'local_atm': Icons.local_atm,
      'attach_money': Icons.attach_money,
      'currency_exchange': Icons.currency_exchange,
      'wallet': Icons.wallet,
      'payment': Icons.payment,
      'receipt_long': Icons.receipt_long,
      'loyalty': Icons.loyalty,
      'card_membership': Icons.card_membership,
      'local_mall': Icons.local_mall,
      'store': Icons.store,
      'business': Icons.business,
      'apartment': Icons.apartment,
      'flight_takeoff': Icons.flight_takeoff,
    };
    return iconMap[iconName] ?? Icons.account_balance_wallet;
  }
}

class WalletTransfer {
  final String id;
  final String fromWalletId;
  final String toWalletId;
  final double amount;
  final String? note;
  final DateTime date;
  final DateTime createdAt;

  const WalletTransfer({
    required this.id,
    required this.fromWalletId,
    required this.toWalletId,
    required this.amount,
    this.note,
    required this.date,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'fromWalletId': fromWalletId,
      'toWalletId': toWalletId,
      'amount': amount,
      'note': note,
      'date': date.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory WalletTransfer.fromMap(Map<String, dynamic> map) {
    return WalletTransfer(
      id: map['id'] as String,
      fromWalletId: map['fromWalletId'] as String,
      toWalletId: map['toWalletId'] as String,
      amount: map['amount'] as double,
      note: map['note'] as String?,
      date: DateTime.parse(map['date'] as String),
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }
}
