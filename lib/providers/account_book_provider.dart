import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../services/database_service.dart';

class AccountBookProvider extends ChangeNotifier {
  final DatabaseService _db = DatabaseService();
  
  List<AccountBook> _accountBooks = [];
  AccountBook? _currentAccountBook;
  bool _isLoading = false;
  String? _error;

  List<AccountBook> get accountBooks => _accountBooks;
  AccountBook? get currentAccountBook => _currentAccountBook;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadData() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _accountBooks = await _db.getAllAccountBooks();
      
      if (_accountBooks.isNotEmpty) {
        if (_currentAccountBook == null) {
          _currentAccountBook = _accountBooks.firstWhere(
            (b) => b.isDefault,
            orElse: () => _accountBooks.first,
          );
        } else {
          final exists = _accountBooks.any((b) => b.id == _currentAccountBook!.id);
          if (!exists) {
            _currentAccountBook = _accountBooks.firstWhere(
              (b) => b.isDefault,
              orElse: () => _accountBooks.first,
            );
          }
        }
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> switchAccountBook(String accountBookId) async {
    final book = _accountBooks.firstWhere(
      (b) => b.id == accountBookId,
      orElse: () => _accountBooks.first,
    );
    _currentAccountBook = book;
    notifyListeners();
  }

  Future<AccountBook> createAccountBook({
    required String name,
    required String iconName,
    required int color,
    String? description,
    bool isEncrypted = false,
    String? encryptedPassword,
  }) async {
    final now = DateTime.now();
    final book = AccountBook(
      id: const Uuid().v4(),
      name: name,
      iconName: iconName,
      color: color,
      description: description,
      isDefault: false,
      isEncrypted: isEncrypted,
      encryptedPassword: encryptedPassword,
      sortOrder: _accountBooks.length,
      createdAt: now,
      updatedAt: now,
    );

    await _db.insertAccountBook(book);
    _accountBooks.add(book);
    notifyListeners();

    return book;
  }

  Future<void> updateAccountBook(AccountBook book) async {
    await _db.updateAccountBook(book);
    
    final index = _accountBooks.indexWhere((b) => b.id == book.id);
    if (index != -1) {
      _accountBooks[index] = book;
      if (_currentAccountBook?.id == book.id) {
        _currentAccountBook = book;
      }
      notifyListeners();
    }
  }

  Future<void> deleteAccountBook(String id, {bool deleteRecords = false}) async {
    final book = _accountBooks.firstWhere((b) => b.id == id);
    
    if (book.isDefault) {
      throw Exception('默认账本不可删除');
    }

    if (deleteRecords) {
      final transactions = await _db.getAllTransactions(accountBookId: id);
      for (var t in transactions) {
        await _db.deleteTransaction(t.id, permanent: true);
      }
    } else {
      final defaultBook = _accountBooks.firstWhere((b) => b.isDefault);
      final transactions = await _db.getAllTransactions(accountBookId: id);
      for (var t in transactions) {
        await _db.updateTransaction(t.copyWith(
          accountBookId: defaultBook.id,
          updatedAt: DateTime.now(),
        ));
      }
    }

    await _db.deleteAccountBook(id);
    _accountBooks.removeWhere((b) => b.id == id);
    
    if (_currentAccountBook?.id == id) {
      _currentAccountBook = _accountBooks.firstWhere(
        (b) => b.isDefault,
        orElse: () => _accountBooks.first,
      );
    }
    
    notifyListeners();
  }

  Future<void> reorderAccountBooks(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex--;
    
    final item = _accountBooks.removeAt(oldIndex);
    _accountBooks.insert(newIndex, item);
    
    for (var i = 0; i < _accountBooks.length; i++) {
      final updated = _accountBooks[i].copyWith(sortOrder: i);
      await _db.updateAccountBook(updated);
      _accountBooks[i] = updated;
    }
    
    notifyListeners();
  }

  Future<void> setAccountBookEncryption(String id, bool isEncrypted, String? password) async {
    final index = _accountBooks.indexWhere((b) => b.id == id);
    if (index == -1) return;

    final updated = _accountBooks[index].copyWith(
      isEncrypted: isEncrypted,
      encryptedPassword: password,
      updatedAt: DateTime.now(),
    );
    
    await updateAccountBook(updated);
  }

  bool verifyAccountBookPassword(String id, String password) {
    final book = _accountBooks.firstWhere((b) => b.id == id);
    return book.encryptedPassword == password;
  }

  Future<Map<String, double>> getAccountBookStats(String accountBookId) async {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 0);

    final transactions = await _db.getAllTransactions(
      accountBookId: accountBookId,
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

    return {
      'income': income,
      'expense': expense,
      'balance': income - expense,
      'count': transactions.length.toDouble(),
    };
  }
}
