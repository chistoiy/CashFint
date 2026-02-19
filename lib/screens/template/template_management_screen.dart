import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../core/theme/theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/utils.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';

class TemplateManagementScreen extends StatefulWidget {
  const TemplateManagementScreen({super.key});

  @override
  State<TemplateManagementScreen> createState() => _TemplateManagementScreenState();
}

class _TemplateManagementScreenState extends State<TemplateManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('模板管理'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: '支出模板'),
            Tab(text: '收入模板'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          _TemplateList(type: RecordType.expense),
          _TemplateList(type: RecordType.income),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddTemplateDialog(
          _tabController.index == 0 ? RecordType.expense : RecordType.income,
        ),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAddTemplateDialog(RecordType type) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => _AddTemplateSheet(type: type),
    );
  }
}

class _TemplateList extends StatelessWidget {
  final RecordType type;

  const _TemplateList({required this.type});

  @override
  Widget build(BuildContext context) {
    return Consumer<TransactionProvider>(
      builder: (context, provider, child) {
        final templates = provider.templates
            .where((t) => t.type == type)
            .toList();

        if (templates.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.bookmark_border, size: 64, color: AppColors.textHint),
                const SizedBox(height: 16),
                const Text('暂无模板', style: AppTextStyles.bodySecondary),
                const SizedBox(height: 8),
                const Text('点击右下角按钮添加模板', style: AppTextStyles.caption),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: templates.length,
          itemBuilder: (context, index) {
            final template = templates[index];
            final category = template.categoryId != null
                ? provider.getCategoryById(template.categoryId!)
                : null;

            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: (category?.color ?? AppColors.primary).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _getCategoryIcon(category?.iconName ?? 'more_horiz'),
                    color: category?.color ?? AppColors.primary,
                  ),
                ),
                title: Text(template.name),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (template.amount != null)
                      Text(
                        '¥${NumberUtils.formatCurrency(template.amount!)}',
                        style: TextStyle(
                          color: type == RecordType.expense
                              ? AppColors.expense
                              : AppColors.income,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    if (template.note != null && template.note!.isNotEmpty)
                      Text(
                        template.note!,
                        style: AppTextStyles.caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: AppColors.textSecondary),
                      onPressed: () => _showEditTemplate(context, template),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: AppColors.error),
                      onPressed: () => _deleteTemplate(context, provider, template),
                    ),
                  ],
                ),
                onTap: () => _showEditTemplate(context, template),
              ),
            );
          },
        );
      },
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

  void _showEditTemplate(BuildContext context, TransactionTemplate template) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => _AddTemplateSheet(
        type: template.type,
        existingTemplate: template,
      ),
    );
  }

  void _deleteTemplate(
    BuildContext context,
    TransactionProvider provider,
    TransactionTemplate template,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认删除'),
        content: Text('确定要删除模板"${template.name}"吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              provider.deleteTemplate(template.id);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('模板已删除')),
              );
            },
            child: const Text('删除', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}

class _AddTemplateSheet extends StatefulWidget {
  final RecordType type;
  final TransactionTemplate? existingTemplate;

  const _AddTemplateSheet({
    required this.type,
    this.existingTemplate,
  });

  @override
  State<_AddTemplateSheet> createState() => _AddTemplateSheetState();
}

class _AddTemplateSheetState extends State<_AddTemplateSheet> {
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  String? _selectedCategoryId;
  List<String> _selectedTagIds = [];
  bool get isEditing => widget.existingTemplate != null;

  @override
  void initState() {
    super.initState();
    if (isEditing) {
      _nameController.text = widget.existingTemplate!.name;
      if (widget.existingTemplate!.amount != null) {
        _amountController.text = widget.existingTemplate!.amount.toString();
      }
      _noteController.text = widget.existingTemplate!.note ?? '';
      _selectedCategoryId = widget.existingTemplate!.categoryId;
      _selectedTagIds = widget.existingTemplate!.tagIds;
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
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isEditing ? '编辑模板' : '添加模板',
                  style: AppTextStyles.title,
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: '模板名称',
                hintText: '如：每月房租',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: '金额（可选）',
                prefixText: '¥',
              ),
            ),
            const SizedBox(height: 12),
            Consumer<TransactionProvider>(
              builder: (context, provider, child) {
                final categories = widget.type == RecordType.income
                    ? provider.incomeCategories
                    : provider.expenseCategories;

                return DropdownButtonFormField<String>(
                  value: _selectedCategoryId,
                  decoration: const InputDecoration(labelText: '分类'),
                  items: categories.map((c) {
                    return DropdownMenuItem(
                      value: c.id,
                      child: Row(
                        children: [
                          Icon(
                            _getCategoryIcon(c.iconName),
                            size: 20,
                            color: c.color,
                          ),
                          const SizedBox(width: 8),
                          Text(c.name),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedCategoryId = value;
                    });
                  },
                );
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              maxLength: AppConstants.maxNoteLength,
              decoration: const InputDecoration(
                labelText: '备注（可选）',
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            Consumer<TransactionProvider>(
              builder: (context, provider, child) {
                if (provider.tags.isEmpty) {
                  return const Text('暂无标签可添加', style: AppTextStyles.caption);
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('标签', style: AppTextStyles.subtitle),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: provider.tags.map((tag) {
                        final isSelected = _selectedTagIds.contains(tag.id);
                        return FilterChip(
                          label: Text(tag.name),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _selectedTagIds.add(tag.id);
                              } else {
                                _selectedTagIds.remove(tag.id);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _save,
                child: Text(isEditing ? '保存' : '添加'),
              ),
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

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入模板名称')),
      );
      return;
    }

    final now = DateTime.now();
    final provider = context.read<TransactionProvider>();

    final amount = _amountController.text.isNotEmpty
        ? double.tryParse(_amountController.text)
        : null;

    if (isEditing) {
      final updated = widget.existingTemplate!.copyWith(
        name: name,
        amount: amount,
        categoryId: _selectedCategoryId,
        tagIds: _selectedTagIds,
        note: _noteController.text.isEmpty ? null : _noteController.text,
        updatedAt: now,
      );
      provider.updateTemplate(updated);
    } else {
      final template = TransactionTemplate(
        id: const Uuid().v4(),
        name: name,
        type: widget.type,
        amount: amount,
        categoryId: _selectedCategoryId,
        tagIds: _selectedTagIds,
        note: _noteController.text.isEmpty ? null : _noteController.text,
        createdAt: now,
        updatedAt: now,
      );
      provider.addTemplate(template);
    }

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(isEditing ? '模板已更新' : '模板已添加')),
    );
  }
}
