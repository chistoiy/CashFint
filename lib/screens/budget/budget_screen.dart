import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/utils.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  int _selectedYear = DateTime.now().year;
  int _selectedMonth = DateTime.now().month;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BudgetProvider>().loadBudgets(
            year: _selectedYear,
            month: _selectedMonth,
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('预算管理'),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            decoration: NeuStyles.iconButton(radius: 12),
            child: IconButton(
              icon: const Icon(Icons.history),
              onPressed: () {},
            ),
          ),
        ],
      ),
      body: Consumer2<BudgetProvider, TransactionProvider>(
        builder: (context, budgetProvider, transactionProvider, child) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildMonthSelector(),
                const SizedBox(height: 20),
                _buildTotalBudgetCard(budgetProvider, transactionProvider),
                const SizedBox(height: 20),
                _buildCategoryBudgetList(budgetProvider, transactionProvider),
              ],
            ),
          );
        },
      ),
      floatingActionButton: Container(
        decoration: NeuStyles.floatingButton(),
        child: FloatingActionButton(
          onPressed: () => _showAddBudgetDialog(),
          backgroundColor: AppColors.background,
          elevation: 0,
          child: const Icon(Icons.add, color: AppColors.primary),
        ),
      ),
    );
  }

  Widget _buildMonthSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: NeuStyles.convex(radius: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            decoration: NeuStyles.iconButton(radius: 10),
            child: IconButton(
              icon: const Icon(Icons.chevron_left, size: 20),
              onPressed: () {
                setState(() {
                  if (_selectedMonth == 1) {
                    _selectedMonth = 12;
                    _selectedYear--;
                  } else {
                    _selectedMonth--;
                  }
                });
                context.read<BudgetProvider>().loadBudgets(
                      year: _selectedYear,
                      month: _selectedMonth,
                    );
              },
            ),
          ),
          const SizedBox(width: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: NeuStyles.concave(radius: 12),
            child: Text(
              '$_selectedYear年$_selectedMonth月',
              style: AppTextStyles.subtitle,
            ),
          ),
          const SizedBox(width: 16),
          Container(
            decoration: NeuStyles.iconButton(radius: 10),
            child: IconButton(
              icon: const Icon(Icons.chevron_right, size: 20),
              onPressed: _selectedYear == DateTime.now().year &&
                      _selectedMonth == DateTime.now().month
                  ? null
                  : () {
                      setState(() {
                        if (_selectedMonth == 12) {
                          _selectedMonth = 1;
                          _selectedYear++;
                        } else {
                          _selectedMonth++;
                        }
                      });
                      context.read<BudgetProvider>().loadBudgets(
                            year: _selectedYear,
                            month: _selectedMonth,
                          );
                    },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTotalBudgetCard(
    BudgetProvider budgetProvider,
    TransactionProvider transactionProvider,
  ) {
    final budget = budgetProvider.getMonthlyBudget(_selectedYear, _selectedMonth);
    final spent = _getMonthExpense(transactionProvider);
    final remaining = (budget?.amount ?? 0) - spent;
    final percentage = budget != null && budget.amount > 0 ? spent / budget.amount : 0.0;

    Color progressColor;
    if (percentage >= 1.0) {
      progressColor = AppColors.budgetExceeded;
    } else if (percentage >= 0.8) {
      progressColor = AppColors.budgetWarning;
    } else {
      progressColor = AppColors.budgetNormal;
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: NeuStyles.convex(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('月度预算', style: AppTextStyles.subtitle),
              if (budget == null)
                TextButton(
                  onPressed: () => _showAddBudgetDialog(),
                  child: const Text('设置预算'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            budget != null ? '¥${NumberUtils.formatCurrency(budget.amount)}' : '未设置',
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: NeuStyles.concave(radius: 8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: percentage.clamp(0.0, 1.0),
                backgroundColor: AppColors.divider,
                valueColor: AlwaysStoppedAnimation(progressColor),
                minHeight: 12,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildBudgetInfo('已用', '¥${NumberUtils.formatCurrency(spent)}', AppColors.expense),
              _buildBudgetInfo('剩余', '¥${NumberUtils.formatCurrency(remaining > 0 ? remaining : 0)}', AppColors.income),
              _buildBudgetInfo('使用率', NumberUtils.formatPercent(percentage), progressColor),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBudgetInfo(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: NeuStyles.concave(radius: 12),
      child: Column(
        children: [
          Text(label, style: AppTextStyles.caption),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryBudgetList(
    BudgetProvider budgetProvider,
    TransactionProvider transactionProvider,
  ) {
    final categoryBudgets = budgetProvider.budgets
        .where((b) => b.budgetType == BudgetType.categoryMonthly)
        .toList();

    if (categoryBudgets.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        decoration: NeuStyles.convex(radius: 20),
        child: Center(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: NeuStyles.circle(),
                child: Icon(Icons.pie_chart_outline, size: 32, color: AppColors.textHint),
              ),
              const SizedBox(height: 16),
              Text('暂无分类预算', style: AppTextStyles.bodySecondary),
              const SizedBox(height: 8),
              Text('点击右下角按钮添加分类预算', style: AppTextStyles.caption),
            ],
          ),
        ),
      );
    }

    return Container(
      decoration: NeuStyles.convex(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('分类预算', style: AppTextStyles.subtitle),
                TextButton(
                  onPressed: () => _showAddBudgetDialog(isCategory: true),
                  child: const Text('添加'),
                ),
              ],
            ),
          ),
          ...categoryBudgets.map((budget) {
            final category = transactionProvider.getCategoryById(budget.categoryId ?? '');
            final spent = _getCategoryExpense(transactionProvider, budget.categoryId ?? '');
            final percentage = budget.amount > 0 ? spent / budget.amount : 0.0;

            return _buildCategoryBudgetItem(
              categoryName: category?.name ?? '未知分类',
              budget: budget.amount,
              spent: spent,
              percentage: percentage,
              color: category?.color ?? AppColors.primary,
            );
          }),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildCategoryBudgetItem({
    required String categoryName,
    required double budget,
    required double spent,
    required double percentage,
    required Color color,
  }) {
    Color statusColor;
    if (percentage >= 1.0) {
      statusColor = AppColors.budgetExceeded;
    } else if (percentage >= 0.8) {
      statusColor = AppColors.budgetWarning;
    } else {
      statusColor = AppColors.budgetNormal;
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      padding: const EdgeInsets.all(14),
      decoration: NeuStyles.concave(radius: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 8),
                  Text(categoryName, style: AppTextStyles.body),
                ],
              ),
              Text(
                '¥${NumberUtils.formatCurrency(spent)} / ¥${NumberUtils.formatCurrency(budget)}',
                style: AppTextStyles.caption,
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: percentage.clamp(0.0, 1.0),
              backgroundColor: AppColors.divider,
              valueColor: AlwaysStoppedAnimation(statusColor),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '剩余 ¥${NumberUtils.formatCurrency((budget - spent) > 0 ? budget - spent : 0)}',
                style: AppTextStyles.caption,
              ),
              Text(
                NumberUtils.formatPercent(percentage),
                style: AppTextStyles.caption.copyWith(color: statusColor),
              ),
            ],
          ),
        ],
      ),
    );
  }

  double _getMonthExpense(TransactionProvider provider) {
    final startOfMonth = DateTime(_selectedYear, _selectedMonth, 1);
    final endOfMonth = DateTime(_selectedYear, _selectedMonth + 1, 1);

    return provider.transactions
        .where((t) =>
            t.type == RecordType.expense &&
            t.date.isAfter(startOfMonth) &&
            t.date.isBefore(endOfMonth))
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double _getCategoryExpense(TransactionProvider provider, String categoryId) {
    final startOfMonth = DateTime(_selectedYear, _selectedMonth, 1);
    final endOfMonth = DateTime(_selectedYear, _selectedMonth + 1, 1);

    return provider.transactions
        .where((t) =>
            t.type == RecordType.expense &&
            t.categoryId == categoryId &&
            t.date.isAfter(startOfMonth) &&
            t.date.isBefore(endOfMonth))
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  void _showAddBudgetDialog({bool isCategory = false}) {
    final amountController = TextEditingController();
    String? selectedCategoryId;
    double alertThreshold1 = 0.8;
    double alertThreshold2 = 1.0;
    bool isEnabled = true;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: AppColors.background,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(isCategory ? '添加分类预算' : '设置月度预算'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  decoration: NeuStyles.concave(radius: 12),
                  child: TextField(
                    controller: amountController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: '预算金额',
                      prefixText: '¥',
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                  ),
                ),
                if (isCategory) ...[
                  const SizedBox(height: 16),
                  Consumer<TransactionProvider>(
                    builder: (context, provider, child) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: NeuStyles.concave(radius: 12),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            isDense: true,
                            hint: const Text('选择分类'),
                            value: selectedCategoryId,
                            isExpanded: true,
                            items: provider.expenseCategories.map((c) {
                              return DropdownMenuItem(
                                value: c.id,
                                child: Row(
                                  children: [
                                    Icon(_getCategoryIcon(c.iconName), size: 18, color: c.color),
                                    const SizedBox(width: 8),
                                    Text(c.name),
                                  ],
                                ),
                              );
                            }).toList(),
                            onChanged: (value) {
                              setState(() => selectedCategoryId = value);
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ],
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: NeuStyles.convex(radius: 12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Text('预警1: ${(alertThreshold1 * 100).toInt()}%', style: AppTextStyles.caption),
                          Expanded(
                            child: Slider(
                              value: alertThreshold1,
                              min: 0.1,
                              max: 0.9,
                              divisions: 8,
                              onChanged: (value) {
                                setState(() => alertThreshold1 = value);
                              },
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Text('预警2: ${(alertThreshold2 * 100).toInt()}%', style: AppTextStyles.caption),
                          Expanded(
                            child: Slider(
                              value: alertThreshold2,
                              min: 0.5,
                              max: 1.0,
                              divisions: 5,
                              onChanged: (value) {
                                setState(() => alertThreshold2 = value);
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: NeuStyles.convex(radius: 12),
                  child: SwitchListTile(
                    title: const Text('启用预算'),
                    value: isEnabled,
                    onChanged: (value) {
                      setState(() => isEnabled = value);
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            ElevatedButton(
              onPressed: () async {
                final amount = double.tryParse(amountController.text);
                if (amount == null || amount <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('请输入有效金额')),
                  );
                  return;
                }

                if (isCategory && selectedCategoryId == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('请选择分类')),
                  );
                  return;
                }

                final budget = Budget(
                  id: const Uuid().v4(),
                  budgetType: isCategory ? BudgetType.categoryMonthly : BudgetType.monthly,
                  amount: amount,
                  categoryId: selectedCategoryId,
                  year: _selectedYear,
                  month: _selectedMonth,
                  alertThreshold1: alertThreshold1,
                  alertThreshold2: alertThreshold2,
                  isEnabled: isEnabled,
                  createdAt: DateTime.now(),
                  updatedAt: DateTime.now(),
                );

                await context.read<BudgetProvider>().addBudget(budget);

                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('预算已设置')),
                  );
                }
              },
              child: const Text('确定'),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getCategoryIcon(String iconName) {
    final iconMap = {
      'restaurant': Icons.restaurant,
      'directions_car': Icons.directions_car,
      'shopping_bag': Icons.shopping_bag,
      'home': Icons.home,
      'movie': Icons.movie,
      'more_horiz': Icons.more_horiz,
      'account_balance_wallet': Icons.account_balance_wallet,
      'work': Icons.work,
      'trending_up': Icons.trending_up,
      'card_giftcard': Icons.card_giftcard,
    };
    return iconMap[iconName] ?? Icons.more_horiz;
  }
}
