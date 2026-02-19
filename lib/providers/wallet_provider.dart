import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../services/database_service.dart';

class WalletProvider extends ChangeNotifier {
  final DatabaseService _db = DatabaseService();
  
  List<Wallet> _wallets = [];
  bool _isLoading = false;
  String? _error;
  String? _defaultWalletId;

  List<Wallet> get wallets => _wallets.where((w) => !w.isHidden).toList();
  List<Wallet> get allWallets => _wallets;
  bool get isLoading => _isLoading;
  String? get error => _error;
  Wallet? get defaultWallet => _defaultWalletId != null 
      ? _wallets.firstWhere((w) => w.id == _defaultWalletId, orElse: () => _wallets.first)
      : (_wallets.isNotEmpty ? _wallets.first : null);

  double get totalBalance => _wallets.fold(0, (sum, w) => sum + w.currentBalance);

  Future<void> loadData() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _wallets = await _db.getAllWallets();
      _defaultWalletId = _wallets.firstWhere((w) => w.isDefault, orElse: () => _wallets.first).id;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Wallet> createWallet({
    required String name,
    required String iconName,
    required int color,
    double initialBalance = 0,
    String? description,
    String currency = 'CNY',
    bool isEncrypted = false,
    String? encryptedPassword,
  }) async {
    final now = DateTime.now();
    final wallet = Wallet(
      id: const Uuid().v4(),
      name: name,
      iconName: iconName,
      color: color,
      initialBalance: initialBalance,
      currentBalance: initialBalance,
      description: description,
      isDefault: false,
      sortOrder: _wallets.length,
      currency: currency,
      isEncrypted: isEncrypted,
      encryptedPassword: encryptedPassword,
      createdAt: now,
      updatedAt: now,
    );

    await _db.insertWallet(wallet);
    _wallets.add(wallet);
    notifyListeners();

    return wallet;
  }

  Future<void> updateWallet(Wallet wallet) async {
    await _db.updateWallet(wallet);
    
    final index = _wallets.indexWhere((w) => w.id == wallet.id);
    if (index != -1) {
      _wallets[index] = wallet;
      notifyListeners();
    }
  }

  Future<void> deleteWallet(String id) async {
    final wallet = _wallets.firstWhere((w) => w.id == id);
    
    if (wallet.isDefault) {
      throw Exception('默认钱包不可删除');
    }

    await _db.deleteWallet(id);
    _wallets.removeWhere((w) => w.id == id);
    notifyListeners();
  }

  Future<void> transferBetweenWallets({
    required String fromWalletId,
    required String toWalletId,
    required double amount,
    String? note,
  }) async {
    if (fromWalletId == toWalletId) {
      throw Exception('不能向同一个钱包转账');
    }

    final fromWallet = _wallets.firstWhere((w) => w.id == fromWalletId);
    if (fromWallet.currentBalance < amount) {
      throw Exception('余额不足');
    }

    final transfer = WalletTransfer(
      id: const Uuid().v4(),
      fromWalletId: fromWalletId,
      toWalletId: toWalletId,
      amount: amount,
      note: note,
      date: DateTime.now(),
      createdAt: DateTime.now(),
    );

    await _db.insertWalletTransfer(transfer);
    
    await loadData();
  }

  Future<void> adjustBalance(String walletId, double newBalance, String reason) async {
    final index = _wallets.indexWhere((w) => w.id == walletId);
    if (index == -1) return;

    final wallet = _wallets[index];
    final updated = wallet.copyWith(
      currentBalance: newBalance,
      updatedAt: DateTime.now(),
    );
    
    await updateWallet(updated);
  }

  Future<void> reorderWallets(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex--;
    
    final item = _wallets.removeAt(oldIndex);
    _wallets.insert(newIndex, item);
    
    for (var i = 0; i < _wallets.length; i++) {
      final updated = _wallets[i].copyWith(sortOrder: i);
      await _db.updateWallet(updated);
      _wallets[i] = updated;
    }
    
    notifyListeners();
  }

  Future<void> hideWallet(String id) async {
    final wallet = _wallets.firstWhere((w) => w.id == id);
    if (wallet.isDefault) {
      throw Exception('默认钱包不可隐藏');
    }
    
    final updated = wallet.copyWith(isHidden: true, updatedAt: DateTime.now());
    await updateWallet(updated);
  }

  Future<void> showWallet(String id) async {
    final index = _wallets.indexWhere((w) => w.id == id);
    if (index == -1) return;

    final updated = _wallets[index].copyWith(isHidden: false, updatedAt: DateTime.now());
    await updateWallet(updated);
  }

  void setDefaultWallet(String id) {
    _defaultWalletId = id;
    notifyListeners();
  }

  Wallet? getWalletById(String id) {
    try {
      return _wallets.firstWhere((w) => w.id == id);
    } catch (e) {
      return null;
    }
  }

  Future<Map<String, dynamic>> getWalletStats(String walletId) async {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 0);

    final transactions = await _db.getAllTransactions(
      walletId: walletId,
      startDate: startOfMonth,
      endDate: endOfMonth,
      isDeleted: false,
    );

    double income = 0;
    double expense = 0;

    for (var t in transactions) {
      if (t.type == RecordType.income) {
        income += t.amount;
      } else if (t.type == RecordType.expense) {
        expense += t.amount;
      }
    }

    final wallet = getWalletById(walletId);
    
    return {
      'income': income,
      'expense': expense,
      'balance': income - expense,
      'currentBalance': wallet?.currentBalance ?? 0,
      'count': transactions.length,
    };
  }

  Future<List<WalletTransfer>> getWalletTransferHistory(String walletId) async {
    return await _db.getWalletTransfers(walletId: walletId);
  }
}
