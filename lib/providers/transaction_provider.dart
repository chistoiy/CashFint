import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/database_service.dart';

class TransactionProvider extends ChangeNotifier {
  final DatabaseService _db = DatabaseService();

  List<TransactionRecord> _transactions = [];
  List<Category> _categories = [];
  List<Tag> _tags = [];
  List<TransactionTemplate> _templates = [];
  bool _isLoading = false;

  List<TransactionRecord> get transactions => _transactions;
  List<Category> get categories => _categories;
  List<Tag> get tags => _tags;
  List<TransactionTemplate> get templates => _templates;
  bool get isLoading => _isLoading;

  List<Category> get incomeCategories =>
      _categories.where((c) => c.type == RecordType.income.index && !c.isHidden).toList();

  List<Category> get expenseCategories =>
      _categories.where((c) => c.type == RecordType.expense.index && !c.isHidden).toList();

  Future<void> loadData() async {
    _isLoading = true;
    notifyListeners();

    try {
      _categories = await _db.getAllCategories();
      _tags = await _db.getAllTags();
      _templates = await _db.getAllTemplates();
      _transactions = await _db.getAllTransactions(isDeleted: false);
    } catch (e) {
      debugPrint('Error loading data: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadTransactions({
    DateTime? startDate,
    DateTime? endDate,
    RecordType? type,
    String? categoryId,
    String? tagId,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      _transactions = await _db.getAllTransactions(
        startDate: startDate,
        endDate: endDate,
        type: type,
        categoryId: categoryId,
        tagId: tagId,
        isDeleted: false,
      );
    } catch (e) {
      debugPrint('Error loading transactions: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> addTransaction(TransactionRecord record) async {
    await _db.insertTransaction(record);
    _transactions.insert(0, record);
    notifyListeners();
  }

  Future<void> updateTransaction(TransactionRecord record) async {
    final oldRecord = _transactions.firstWhere((t) => t.id == record.id);
    
    if (oldRecord.walletId != null) {
      final wallet = await _db.getWalletById(oldRecord.walletId!);
      if (wallet != null) {
        double newBalance = wallet.currentBalance;
        
        if (oldRecord.type == RecordType.income) {
          newBalance -= oldRecord.amount;
        } else if (oldRecord.type == RecordType.expense) {
          newBalance += oldRecord.amount;
        }
        
        await _db.updateWallet(wallet.copyWith(
          currentBalance: newBalance,
          updatedAt: DateTime.now(),
        ));
      }
    }
    
    if (record.walletId != null) {
      final wallet = await _db.getWalletById(record.walletId!);
      if (wallet != null) {
        double newBalance = wallet.currentBalance;
        
        if (record.type == RecordType.income) {
          newBalance += record.amount;
        } else if (record.type == RecordType.expense) {
          newBalance -= record.amount;
        }
        
        await _db.updateWallet(wallet.copyWith(
          currentBalance: newBalance,
          updatedAt: DateTime.now(),
        ));
      }
    }
    
    await _db.updateTransaction(record);
    final index = _transactions.indexWhere((t) => t.id == record.id);
    if (index != -1) {
      _transactions[index] = record;
      notifyListeners();
    }
  }

  Future<void> deleteTransaction(String id) async {
    await _db.deleteTransaction(id);
    final index = _transactions.indexWhere((t) => t.id == id);
    if (index != -1) {
      final record = _transactions[index];
      _transactions[index] = record.copyWith(
        isDeleted: true,
        deletedAt: DateTime.now(),
      );
    }
    notifyListeners();
  }

  Future<void> restoreTransaction(String id) async {
    await _db.restoreTransaction(id);
    final record = await _db.getTransactionById(id);
    if (record != null) {
      _transactions.insert(0, record);
      notifyListeners();
    }
  }

  Future<void> addCategory(Category category) async {
    await _db.insertCategory(category);
    _categories.add(category);
    _categories.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    notifyListeners();
  }

  Future<void> updateCategory(Category category) async {
    await _db.updateCategory(category);
    final index = _categories.indexWhere((c) => c.id == category.id);
    if (index != -1) {
      _categories[index] = category;
      notifyListeners();
    }
  }

  Future<void> deleteCategory(String id) async {
    await _db.deleteCategory(id);
    _categories.removeWhere((c) => c.id == id);
    notifyListeners();
  }

  Future<void> addTag(Tag tag) async {
    await _db.insertTag(tag);
    _tags.add(tag);
    _tags.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    notifyListeners();
  }

  Future<void> updateTag(Tag tag) async {
    await _db.updateTag(tag);
    final index = _tags.indexWhere((t) => t.id == tag.id);
    if (index != -1) {
      _tags[index] = tag;
      notifyListeners();
    }
  }

  Future<void> deleteTag(String id) async {
    await _db.deleteTag(id);
    _tags.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  Future<void> addTemplate(TransactionTemplate template) async {
    await _db.insertTemplate(template);
    _templates.add(template);
    _templates.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    notifyListeners();
  }

  Future<void> updateTemplate(TransactionTemplate template) async {
    await _db.updateTemplate(template);
    final index = _templates.indexWhere((t) => t.id == template.id);
    if (index != -1) {
      _templates[index] = template;
      notifyListeners();
    }
  }

  Future<void> deleteTemplate(String id) async {
    await _db.deleteTemplate(id);
    _templates.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  Category? getCategoryById(String id) {
    try {
      return _categories.firstWhere((c) => c.id == id);
    } catch (e) {
      return null;
    }
  }

  List<Tag> getTagsByIds(List<String> ids) {
    return _tags.where((t) => ids.contains(t.id)).toList();
  }

  double getTodayIncome() {
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    return _transactions
        .where((t) =>
            t.type == RecordType.income &&
            t.date.isAfter(startOfDay) &&
            t.date.isBefore(endOfDay))
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double getTodayExpense() {
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    return _transactions
        .where((t) =>
            t.type == RecordType.expense &&
            t.date.isAfter(startOfDay) &&
            t.date.isBefore(endOfDay))
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double getMonthIncome() {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 1);

    return _transactions
        .where((t) =>
            t.type == RecordType.income &&
            t.date.isAfter(startOfMonth) &&
            t.date.isBefore(endOfMonth))
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double getMonthExpense() {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 1);

    return _transactions
        .where((t) =>
            t.type == RecordType.expense &&
            t.date.isAfter(startOfMonth) &&
            t.date.isBefore(endOfMonth))
        .fold(0.0, (sum, t) => sum + t.amount);
  }
}
