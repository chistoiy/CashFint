import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/utils.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../services/database_service.dart';

class RecurringTransactionScreen extends StatefulWidget {
  const RecurringTransactionScreen({super.key});

  @override
  State<RecurringTransactionScreen> createState() => _RecurringTransactionScreenState();
}

class _RecurringTransactionScreenState extends State<RecurringTransactionScreen> {
  List<RecurringTransaction> _recurringList = [];
  bool _isLoading = true;
  final DatabaseService _db = DatabaseService();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final list = await _db.getAllRecurringTransactions();
    if (mounted) {
      setState(() {
        _recurringList = list;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('周期记账'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () => _showInfoDialog(),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _recurringList.isEmpty
              ? _buildEmptyState()
              : _buildList(),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddEditDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.replay, size: 80, color: AppColors.textHint),
          const SizedBox(height: 16),
          Text('暂无周期记账', style: AppTextStyles.bodySecondary),
          const SizedBox(height: 8),
          Text('点击右下角按钮添加周期记账', style: AppTextStyles.caption),
        ],
      ),
    );
  }

  Widget _buildList() {
    final enabledList = _recurringList.where((r) => r.isEnabled).toList();
    final disabledList = _recurringList.where((r) => !r.isEnabled).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (enabledList.isNotEmpty) ...[
          const Text('已启用', style: AppTextStyles.subtitle),
          const SizedBox(height: 8),
          ...enabledList.map((r) => _buildItem(r)),
          const SizedBox(height: 16),
        ],
        if (disabledList.isNotEmpty) ...[
          const Text('已暂停', style: AppTextStyles.subtitle),
          const SizedBox(height: 8),
          ...disabledList.map((r) => _buildItem(r)),
        ],
      ],
    );
  }

  Widget _buildItem(RecurringTransaction recurring) {
    final provider = context.read<TransactionProvider>();
    final category = provider.getCategoryById(recurring.categoryId);
    final color = recurring.type == RecordType.income ? AppColors.income : AppColors.expense;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: (category?.color ?? color).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            _getCategoryIcon(category?.iconName ?? 'more_horiz'),
            color: category?.color ?? color,
          ),
        ),
        title: Text(recurring.name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${recurring.recurrenceDescription} · ¥${recurring.amount.toStringAsFixed(2)}',
              style: AppTextStyles.caption,
            ),
            if (recurring.nextOccurrence != null)
              Text(
                '下次: ${AppDateUtils.formatDateCN(recurring.nextOccurrence!)}',
                style: AppTextStyles.caption.copyWith(color: AppColors.primary),
              ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Switch(
              value: recurring.isEnabled,
              onChanged: (value) => _toggleEnabled(recurring, value),
            ),
            PopupMenuButton<String>(
              onSelected: (action) => _handleAction(action, recurring),
              itemBuilder: (context) => [
                const PopupMenuItem(value: 'edit', child: Text('编辑')),
                const PopupMenuItem(value: 'delete', child: Text('删除')),
              ],
            ),
          ],
        ),
        onTap: () => _showAddEditDialog(existing: recurring),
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

  Future<void> _toggleEnabled(RecurringTransaction recurring, bool value) async {
    final updated = recurring.copyWith(
      isEnabled: value,
      updatedAt: DateTime.now(),
    );
    await _db.updateRecurringTransaction(updated);
    _loadData();
  }

  void _handleAction(String action, RecurringTransaction recurring) {
    switch (action) {
      case 'edit':
        _showAddEditDialog(existing: recurring);
        break;
      case 'delete':
        _deleteRecurring(recurring);
        break;
    }
  }

  Future<void> _deleteRecurring(RecurringTransaction recurring) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认删除'),
        content: Text('确定要删除周期记账"${recurring.name}"吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('删除', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _db.deleteRecurringTransaction(recurring.id);
      _loadData();
    }
  }

  void _showAddEditDialog({RecurringTransaction? existing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => _AddRecurringSheet(
        existing: existing,
        onSaved: _loadData,
      ),
    );
  }

  void _showInfoDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('周期记账说明'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('周期记账可以自动在指定日期创建收支记录。'),
            SizedBox(height: 8),
            Text('• 每日：每天自动记账'),
            Text('• 每周：每周指定日期自动记账'),
            Text('• 每月：每月指定日期自动记账'),
            Text('• 每年：每年指定日期自动记账'),
            SizedBox(height: 8),
            Text('您可以随时暂停或启用周期记账。'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }
}

class _AddRecurringSheet extends StatefulWidget {
  final RecurringTransaction? existing;
  final VoidCallback onSaved;

  const _AddRecurringSheet({
    this.existing,
    required this.onSaved,
  });

  @override
  State<_AddRecurringSheet> createState() => _AddRecurringSheetState();
}

class _AddRecurringSheetState extends State<_AddRecurringSheet> {
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  RecordType _type = RecordType.expense;
  String? _categoryId;
  String? _walletId;
  RecurrenceType _recurrenceType = RecurrenceType.monthly;
  int _recurrenceInterval = 1;
  int _recurrenceDay = 1;
  DateTime _startDate = DateTime.now();
  DateTime? _endDate;
  int? _maxOccurrences;
  final DatabaseService _db = DatabaseService();

  bool get isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    if (isEditing) {
      final e = widget.existing!;
      _nameController.text = e.name;
      _amountController.text = e.amount.toString();
      _noteController.text = e.note ?? '';
      _type = e.type;
      _categoryId = e.categoryId;
      _walletId = e.walletId;
      _recurrenceType = e.recurrenceType;
      _recurrenceInterval = e.recurrenceInterval;
      _recurrenceDay = e.recurrenceDay ?? 1;
      _startDate = e.startDate;
      _endDate = e.endDate;
      _maxOccurrences = e.maxOccurrences;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isEditing ? '编辑周期记账' : '新建周期记账',
                  style: AppTextStyles.heading2,
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 20),
            
            Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _type = RecordType.expense),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: _type == RecordType.expense
                              ? AppColors.expense
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '支出',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _type == RecordType.expense
                                ? Colors.white
                                : AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _type = RecordType.income),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: _type == RecordType.income
                              ? AppColors.income
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '收入',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _type == RecordType.income
                                ? Colors.white
                                : AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: '名称',
                hintText: '如：每月房租',
              ),
            ),
            const SizedBox(height: 12),

            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: '金额',
                prefixText: '¥',
              ),
            ),
            const SizedBox(height: 12),

            Consumer<TransactionProvider>(
              builder: (context, provider, child) {
                final categories = _type == RecordType.income
                    ? provider.incomeCategories
                    : provider.expenseCategories;
                return DropdownButtonFormField<String>(
                  value: _categoryId,
                  decoration: const InputDecoration(labelText: '分类'),
                  items: categories.map((c) => DropdownMenuItem(
                    value: c.id,
                    child: Text(c.name),
                  )).toList(),
                  onChanged: (v) => setState(() => _categoryId = v),
                );
              },
            ),
            const SizedBox(height: 12),

            Consumer<WalletProvider>(
              builder: (context, walletProvider, child) {
                return DropdownButtonFormField<String>(
                  value: _walletId,
                  decoration: const InputDecoration(labelText: '钱包'),
                  items: walletProvider.wallets.map((w) => DropdownMenuItem(
                    value: w.id,
                    child: Text(w.name),
                  )).toList(),
                  onChanged: (v) => setState(() => _walletId = v),
                );
              },
            ),
            const SizedBox(height: 16),

            const Text('重复周期', style: AppTextStyles.subtitle),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: RecurrenceType.values.map((t) {
                final isSelected = _recurrenceType == t;
                final labels = {
                  RecurrenceType.daily: '每天',
                  RecurrenceType.weekly: '每周',
                  RecurrenceType.monthly: '每月',
                  RecurrenceType.yearly: '每年',
                };
                return ChoiceChip(
                  label: Text(labels[t]!),
                  selected: isSelected,
                  onSelected: (selected) {
                    if (selected) setState(() => _recurrenceType = t);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: _recurrenceInterval,
                    decoration: const InputDecoration(labelText: '间隔'),
                    items: List.generate(12, (i) => i + 1).map((n) {
                      return DropdownMenuItem(
                        value: n,
                        child: Text('$n'),
                      );
                    }).toList(),
                    onChanged: (v) => setState(() => _recurrenceInterval = v ?? 1),
                  ),
                ),
                const SizedBox(width: 16),
                if (_recurrenceType == RecurrenceType.monthly ||
                    _recurrenceType == RecurrenceType.yearly)
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      value: _recurrenceDay,
                      decoration: const InputDecoration(labelText: '日期'),
                      items: List.generate(28, (i) => i + 1).map((n) {
                        return DropdownMenuItem(
                          value: n,
                          child: Text('$n日'),
                        );
                      }).toList(),
                      onChanged: (v) => setState(() => _recurrenceDay = v ?? 1),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),

            InkWell(
              onTap: _selectStartDate,
              child: InputDecorator(
                decoration: const InputDecoration(labelText: '开始日期'),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(AppDateUtils.formatDateCN(_startDate)),
                    const Icon(Icons.calendar_today, size: 20),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            TextField(
              controller: _noteController,
              decoration: const InputDecoration(
                labelText: '备注（可选）',
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 24),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('取消'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _save,
                    child: Text(isEditing ? '保存' : '创建'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
    );
    if (picked != null) {
      setState(() => _startDate = picked);
    }
  }

  Future<void> _save() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入名称')),
      );
      return;
    }

    final amount = double.tryParse(_amountController.text);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入有效金额')),
      );
      return;
    }

    if (_categoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请选择分类')),
      );
      return;
    }

    final now = DateTime.now();
    final accountBookId = context.read<AccountBookProvider>().currentAccountBook?.id;

    final recurring = RecurringTransaction(
      id: widget.existing?.id ?? const Uuid().v4(),
      name: _nameController.text.trim(),
      type: _type,
      amount: amount,
      categoryId: _categoryId!,
      walletId: _walletId,
      accountBookId: accountBookId,
      recurrenceType: _recurrenceType,
      recurrenceInterval: _recurrenceInterval,
      recurrenceDay: _recurrenceDay,
      startDate: _startDate,
      endDate: _endDate,
      maxOccurrences: _maxOccurrences,
      nextOccurrence: _startDate,
      note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
      isEnabled: true,
      createdAt: widget.existing?.createdAt ?? now,
      updatedAt: now,
    );

    if (isEditing) {
      await _db.updateRecurringTransaction(recurring);
    } else {
      await _db.insertRecurringTransaction(recurring);
    }

    if (mounted) {
      Navigator.pop(context);
      widget.onSaved();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(isEditing ? '周期记账已更新' : '周期记账已创建')),
      );
    }
  }
}
