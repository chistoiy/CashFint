import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../core/theme/theme.dart';
import '../../core/constants/app_constants.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../services/database_service.dart';

class CategoryManagementScreen extends StatefulWidget {
  const CategoryManagementScreen({super.key});

  @override
  State<CategoryManagementScreen> createState() => _CategoryManagementScreenState();
}

class _CategoryManagementScreenState extends State<CategoryManagementScreen>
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
        title: const Text('分类管理'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: '支出分类'),
            Tab(text: '收入分类'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _CategoryList(type: RecordType.expense),
          _CategoryList(type: RecordType.income),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddCategoryDialog(
          _tabController.index == 0 ? RecordType.expense : RecordType.income,
        ),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAddCategoryDialog(RecordType type, {Category? parentCategory}) {
    showDialog(
      context: context,
      builder: (context) => _AddCategoryDialog(type: type, parentCategory: parentCategory),
    );
  }
}

class _CategoryList extends StatefulWidget {
  final RecordType type;

  const _CategoryList({required this.type});

  @override
  State<_CategoryList> createState() => _CategoryListState();
}

class _CategoryListState extends State<_CategoryList> {
  final DatabaseService _db = DatabaseService();

  Future<void> _reorderCategories(List<Category> categories, int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex--;
    
    final item = categories.removeAt(oldIndex);
    categories.insert(newIndex, item);
    
    await _db.updateCategorySortOrder(categories);
    
    if (mounted) {
      context.read<TransactionProvider>().loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<TransactionProvider>(
      builder: (context, provider, child) {
        final allCategories = widget.type == RecordType.expense
            ? provider.expenseCategories
            : provider.incomeCategories;

        final parentCategories = allCategories.where((c) => c.parentId == null).toList();
        final subCategories = allCategories.where((c) => c.parentId != null).toList();

        if (allCategories.isEmpty) {
          return const Center(
            child: Text('暂无分类，点击右下角按钮添加'),
          );
        }

        return ReorderableListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: parentCategories.length,
          onReorder: (oldIndex, newIndex) => _reorderCategories(parentCategories, oldIndex, newIndex),
          itemBuilder: (context, index) {
            final category = parentCategories[index];
            final children = subCategories.where((c) => c.parentId == category.id).toList();
            
            return _buildCategoryWithChildren(category, children, provider);
          },
        );
      },
    );
  }

  Widget _buildCategoryWithChildren(Category category, List<Category> children, TransactionProvider provider) {
    return Column(
      key: ValueKey(category.id),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _CategoryItem(
          category: category,
          onTap: () => _showEditCategoryDialog(category),
          onDelete: category.isDefault ? null : () => _deleteCategory(category),
          onAddSubCategory: () => _showAddSubCategoryDialog(category),
        ),
        ...children.map((child) => Padding(
          padding: const EdgeInsets.only(left: 32),
          child: _CategoryItem(
            category: child,
            isSubCategory: true,
            onTap: () => _showEditCategoryDialog(child),
            onDelete: () => _deleteCategory(child),
          ),
        )),
      ],
    );
  }

  void _showEditCategoryDialog(Category category) {
    showDialog(
      context: context,
      builder: (context) => _AddCategoryDialog(
        type: category.type == RecordType.income.index
            ? RecordType.income
            : RecordType.expense,
        existingCategory: category,
      ),
    );
  }

  void _showAddSubCategoryDialog(Category parentCategory) {
    showDialog(
      context: context,
      builder: (context) => _AddCategoryDialog(
        type: widget.type,
        parentCategory: parentCategory,
      ),
    );
  }

  void _deleteCategory(Category category) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认删除'),
        content: Text('确定要删除分类"${category.name}"吗？\n该分类下的记录将转为默认分类。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () async {
              await context.read<TransactionProvider>().deleteCategory(category.id);
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('分类已删除')),
                );
              }
            },
            child: const Text('删除', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}

class _CategoryItem extends StatelessWidget {
  final Category category;
  final bool isSubCategory;
  final VoidCallback onTap;
  final VoidCallback? onDelete;
  final VoidCallback? onAddSubCategory;

  const _CategoryItem({
    super.key,
    required this.category,
    this.isSubCategory = false,
    required this.onTap,
    this.onDelete,
    this.onAddSubCategory,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: category.color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            _getIconData(category.iconName),
            color: category.color,
          ),
        ),
        title: Row(
          children: [
            if (isSubCategory) ...[
              Icon(Icons.subdirectory_arrow_right, size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 4),
            ],
            Text(category.name),
            if (category.isDefault)
              Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text('默认', style: TextStyle(fontSize: 10)),
              ),
          ],
        ),
        subtitle: Text(
          isSubCategory ? '二级分类' : (category.isDefault ? '默认分类' : '一级分类'),
          style: AppTextStyles.caption,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isSubCategory && onAddSubCategory != null)
              IconButton(
                icon: const Icon(Icons.add, color: AppColors.primary),
                onPressed: onAddSubCategory,
                tooltip: '添加子分类',
              ),
            IconButton(
              icon: const Icon(Icons.edit, color: AppColors.textSecondary),
              onPressed: onTap,
            ),
            if (onDelete != null)
              IconButton(
                icon: const Icon(Icons.delete, color: AppColors.error),
                onPressed: onDelete,
              ),
          ],
        ),
        onTap: onTap,
      ),
    );
  }

  IconData _getIconData(String iconName) {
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
      'local_hospital': Icons.local_hospital,
      'school': Icons.school,
      'sports_esports': Icons.sports_esports,
      'flight': Icons.flight,
      'pets': Icons.pets,
      'local_gas_station': Icons.local_gas_station,
      'local_phone': Icons.local_phone,
      'wifi': Icons.wifi,
      'water_drop': Icons.water_drop,
      'electric_bolt': Icons.electric_bolt,
      'fitness_center': Icons.fitness_center,
      'spa': Icons.spa,
      'child_care': Icons.child_care,
      'celebration': Icons.celebration,
      'card_membership': Icons.card_membership,
    };
    return iconMap[iconName] ?? Icons.more_horiz;
  }
}

class _AddCategoryDialog extends StatefulWidget {
  final RecordType type;
  final Category? existingCategory;
  final Category? parentCategory;

  const _AddCategoryDialog({
    required this.type,
    this.existingCategory,
    this.parentCategory,
  });

  @override
  State<_AddCategoryDialog> createState() => _AddCategoryDialogState();
}

class _AddCategoryDialogState extends State<_AddCategoryDialog> {
  final _nameController = TextEditingController();
  String _selectedIcon = 'more_horiz';
  Color _selectedColor = AppColors.categoryColors.first;
  bool get isEditing => widget.existingCategory != null;
  bool get isSubCategory => widget.parentCategory != null;

  final List<String> _availableIcons = [
    'restaurant',
    'directions_car',
    'shopping_bag',
    'home',
    'movie',
    'more_horiz',
    'account_balance_wallet',
    'work',
    'trending_up',
    'card_giftcard',
    'local_hospital',
    'school',
    'sports_esports',
    'flight',
    'pets',
    'local_gas_station',
    'local_phone',
    'wifi',
    'water_drop',
    'electric_bolt',
    'fitness_center',
    'spa',
    'child_care',
    'celebration',
    'card_membership',
  ];

  @override
  void initState() {
    super.initState();
    if (isEditing) {
      _nameController.text = widget.existingCategory!.name;
      _selectedIcon = widget.existingCategory!.iconName;
      _selectedColor = widget.existingCategory!.color;
    } else if (isSubCategory) {
      _selectedIcon = widget.parentCategory!.iconName;
      _selectedColor = widget.parentCategory!.color;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(isEditing 
          ? '编辑分类' 
          : (isSubCategory ? '添加子分类' : '添加分类')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isSubCategory && !isEditing) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(_getIconData(widget.parentCategory!.iconName), 
                         color: widget.parentCategory!.color, size: 20),
                    const SizedBox(width: 8),
                    Text('父分类: ${widget.parentCategory!.name}', 
                         style: AppTextStyles.body),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            TextField(
              controller: _nameController,
              maxLength: AppConstants.maxCategoryNameLength,
              decoration: const InputDecoration(
                labelText: '分类名称',
                hintText: '请输入分类名称',
              ),
            ),
            const SizedBox(height: 16),
            const Text('选择图标', style: AppTextStyles.subtitle),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _availableIcons.map((iconName) {
                final isSelected = _selectedIcon == iconName;
                return InkWell(
                  onTap: () {
                    setState(() {
                      _selectedIcon = iconName;
                    });
                  },
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? _selectedColor.withValues(alpha: 0.2)
                          : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected ? _selectedColor : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      _getIconData(iconName),
                      color: isSelected ? _selectedColor : AppColors.textSecondary,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            const Text('选择颜色', style: AppTextStyles.subtitle),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AppColors.categoryColors.map((color) {
                final isSelected = _selectedColor.value == color.value;
                return InkWell(
                  onTap: () {
                    setState(() {
                      _selectedColor = color;
                    });
                  },
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected ? AppColors.textPrimary : Colors.transparent,
                        width: 3,
                      ),
                    ),
                    child: isSelected
                        ? const Icon(Icons.check, color: Colors.white, size: 20)
                        : null,
                  ),
                );
              }).toList(),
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
          onPressed: _save,
          child: Text(isEditing ? '保存' : '添加'),
        ),
      ],
    );
  }

  IconData _getIconData(String iconName) {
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
      'local_hospital': Icons.local_hospital,
      'school': Icons.school,
      'sports_esports': Icons.sports_esports,
      'flight': Icons.flight,
      'pets': Icons.pets,
      'local_gas_station': Icons.local_gas_station,
      'local_phone': Icons.local_phone,
      'wifi': Icons.wifi,
      'water_drop': Icons.water_drop,
      'electric_bolt': Icons.electric_bolt,
      'fitness_center': Icons.fitness_center,
      'spa': Icons.spa,
      'child_care': Icons.child_care,
      'celebration': Icons.celebration,
      'card_membership': Icons.card_membership,
    };
    return iconMap[iconName] ?? Icons.more_horiz;
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入分类名称')),
      );
      return;
    }

    final now = DateTime.now();
    final provider = context.read<TransactionProvider>();

    if (isEditing) {
      final updated = widget.existingCategory!.copyWith(
        name: name,
        iconName: _selectedIcon,
        color: _selectedColor,
        updatedAt: now,
      );
      provider.updateCategory(updated);
    } else {
      final category = Category(
        id: const Uuid().v4(),
        name: name,
        type: widget.type.index,
        iconName: _selectedIcon,
        color: _selectedColor,
        parentId: widget.parentCategory?.id,
        createdAt: now,
        updatedAt: now,
      );
      provider.addCategory(category);
    }

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(isEditing ? '分类已更新' : '分类已添加')),
    );
  }
}
