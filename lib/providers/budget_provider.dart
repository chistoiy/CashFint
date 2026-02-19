import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/database_service.dart';

class BudgetProvider extends ChangeNotifier {
  final DatabaseService _db = DatabaseService();

  List<Budget> _budgets = [];
  bool _isLoading = false;

  List<Budget> get budgets => _budgets;
  bool get isLoading => _isLoading;

  Future<void> loadBudgets({int? year, int? month}) async {
    _isLoading = true;
    notifyListeners();

    try {
      _budgets = await _db.getAllBudgets(year: year, month: month);
    } catch (e) {
      debugPrint('Error loading budgets: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> addBudget(Budget budget) async {
    await _db.insertBudget(budget);
    _budgets.add(budget);
    notifyListeners();
  }

  Future<void> updateBudget(Budget budget) async {
    await _db.updateBudget(budget);
    final index = _budgets.indexWhere((b) => b.id == budget.id);
    if (index != -1) {
      _budgets[index] = budget;
      notifyListeners();
    }
  }

  Future<void> deleteBudget(String id) async {
    await _db.deleteBudget(id);
    _budgets.removeWhere((b) => b.id == id);
    notifyListeners();
  }

  Budget? getMonthlyBudget(int year, int month) {
    try {
      return _budgets.firstWhere(
        (b) =>
            b.budgetType == BudgetType.monthly &&
            b.year == year &&
            b.month == month,
      );
    } catch (e) {
      return null;
    }
  }

  Budget? getCategoryBudget(int year, int month, String categoryId) {
    try {
      return _budgets.firstWhere(
        (b) =>
            b.budgetType == BudgetType.categoryMonthly &&
            b.year == year &&
            b.month == month &&
            b.categoryId == categoryId,
      );
    } catch (e) {
      return null;
    }
  }

  Future<double> getBudgetUsage(int year, int month, {String? categoryId}) async {
    return await _db.getTotalExpenseForMonth(year, month, categoryId: categoryId);
  }

  Future<double> getBudgetRemaining(int year, int month, double budgetAmount, {String? categoryId}) async {
    final usage = await getBudgetUsage(year, month, categoryId: categoryId);
    return budgetAmount - usage;
  }

  Future<double> getBudgetPercentage(int year, int month, double budgetAmount, {String? categoryId}) async {
    if (budgetAmount <= 0) return 0;
    final usage = await getBudgetUsage(year, month, categoryId: categoryId);
    return usage / budgetAmount;
  }
}
