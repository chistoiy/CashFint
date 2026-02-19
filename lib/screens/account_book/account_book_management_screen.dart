import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../core/theme/theme.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';

class AccountBookManagementScreen extends StatefulWidget {
  const AccountBookManagementScreen({super.key});

  @override
  State<AccountBookManagementScreen> createState() => _AccountBookManagementScreenState();
}

class _AccountBookManagementScreenState extends State<AccountBookManagementScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AccountBookProvider>().loadData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('账本管理'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showAddEditDialog(),
          ),
        ],
      ),
      body: Consumer<AccountBookProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.accountBooks.isEmpty) {
            return const Center(child: Text('暂无账本'));
          }

          return ReorderableListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: provider.accountBooks.length,
            onReorder: (oldIndex, newIndex) {
              provider.reorderAccountBooks(oldIndex, newIndex);
            },
            itemBuilder: (context, index) {
              final book = provider.accountBooks[index];
              final isCurrent = provider.currentAccountBook?.id == book.id;
              
              return _buildAccountBookCard(book, isCurrent, index);
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddEditDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildAccountBookCard(AccountBook book, bool isCurrent, int index) {
    return Card(
      key: ValueKey(book.id),
      margin: const EdgeInsets.only(bottom: 12),
      color: isCurrent ? AppColors.primary.withValues(alpha: 0.1) : null,
      child: ListTile(
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: book.colorValue.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(book.icon, color: book.colorValue),
        ),
        title: Row(
          children: [
            Text(book.name),
            if (book.isDefault)
              Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text('默认', style: TextStyle(fontSize: 10)),
              ),
            if (book.isEncrypted)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Icon(Icons.lock, size: 16, color: AppColors.warning),
              ),
          ],
        ),
        subtitle: Text(
          book.description ?? '暂无描述',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isCurrent)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text('当前', style: TextStyle(color: Colors.white, fontSize: 12)),
              ),
            PopupMenuButton<String>(
              onSelected: (value) => _handleMenuAction(value, book),
              itemBuilder: (context) => [
                if (!isCurrent)
                  const PopupMenuItem(value: 'switch', child: Text('切换到此账本')),
                const PopupMenuItem(value: 'edit', child: Text('编辑')),
                if (!book.isDefault) ...[
                  const PopupMenuItem(value: 'encrypt', child: Text('设置密码')),
                  const PopupMenuItem(value: 'delete', child: Text('删除')),
                ],
              ],
            ),
          ],
        ),
        onTap: () => _showAccountBookDetail(book),
      ),
    );
  }

  void _handleMenuAction(String action, AccountBook book) {
    switch (action) {
      case 'switch':
        context.read<AccountBookProvider>().switchAccountBook(book.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('已切换到 ${book.name}')),
        );
        break;
      case 'edit':
        _showAddEditDialog(book: book);
        break;
      case 'encrypt':
        _showEncryptDialog(book);
        break;
      case 'delete':
        _showDeleteConfirmDialog(book);
        break;
    }
  }

  void _showAccountBookDetail(AccountBook book) async {
    final stats = await context.read<AccountBookProvider>().getAccountBookStats(book.id);
    
    if (mounted) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (context) => DraggableScrollableSheet(
          initialChildSize: 0.5,
          maxChildSize: 0.8,
          minChildSize: 0.3,
          expand: false,
          builder: (context, scrollController) => Container(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: book.colorValue.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(book.icon, color: book.colorValue, size: 32),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(book.name, style: AppTextStyles.heading2),
                          Text(book.description ?? '暂无描述', style: AppTextStyles.bodySecondary),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    _buildStatCard('本月收入', '¥${stats['income']?.toStringAsFixed(2) ?? '0.00'}', AppColors.income),
                    const SizedBox(width: 12),
                    _buildStatCard('本月支出', '¥${stats['expense']?.toStringAsFixed(2) ?? '0.00'}', AppColors.expense),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildStatCard('本月结余', '¥${stats['balance']?.toStringAsFixed(2) ?? '0.00'}', AppColors.primary),
                    const SizedBox(width: 12),
                    _buildStatCard('记录数', '${stats['count']?.toInt() ?? 0}笔', AppColors.secondary),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }
  }

  Widget _buildStatCard(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppTextStyles.caption.copyWith(color: color)),
            const SizedBox(height: 4),
            Text(value, style: AppTextStyles.heading3.copyWith(color: color)),
          ],
        ),
      ),
    );
  }

  void _showAddEditDialog({AccountBook? book}) {
    final nameController = TextEditingController(text: book?.name ?? '');
    final descController = TextEditingController(text: book?.description ?? '');
    String selectedIcon = book?.iconName ?? 'book';
    int selectedColor = book?.color ?? 0xFF4CAF50;

    final icons = ['book', 'person', 'family_restroom', 'flight', 'work', 'school', 'shopping_bag', 'restaurant', 'directions_car', 'home', 'pets', 'sports_soccer', 'celebration', 'card_giftcard', 'savings'];
    final colors = [0xFF4CAF50, 0xFF2196F3, 0xFFFF9800, 0xFFE91E63, 0xFF9C27B0, 0xFF00BCD4, 0xFFFF5722, 0xFF795548];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(book == null ? '新建账本' : '编辑账本'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: '账本名称',
                    hintText: '最多10个字符',
                  ),
                  maxLength: 10,
                ),
                const SizedBox(height: 16),
                const Text('选择图标', style: AppTextStyles.body),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: icons.map((icon) {
                    final isSelected = selectedIcon == icon;
                    final iconData = {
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
                    }[icon] ?? Icons.book;
                    
                    return InkWell(
                      onTap: () => setState(() => selectedIcon = icon),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.primary.withValues(alpha: 0.2) : Colors.grey.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: isSelected ? Border.all(color: AppColors.primary) : null,
                        ),
                        child: Icon(iconData, color: isSelected ? AppColors.primary : Colors.grey),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                const Text('选择颜色', style: AppTextStyles.body),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: colors.map((color) {
                    final isSelected = selectedColor == color;
                    return InkWell(
                      onTap: () => setState(() => selectedColor = color),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Color(color),
                          shape: BoxShape.circle,
                          border: isSelected ? Border.all(color: Colors.black, width: 3) : null,
                        ),
                        child: isSelected ? const Icon(Icons.check, color: Colors.white, size: 20) : null,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: descController,
                  decoration: const InputDecoration(
                    labelText: '账本描述（可选）',
                  ),
                  maxLines: 2,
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
                final name = nameController.text.trim();
                if (name.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('请输入账本名称')),
                  );
                  return;
                }

                final provider = context.read<AccountBookProvider>();
                
                if (book == null) {
                  await provider.createAccountBook(
                    name: name,
                    iconName: selectedIcon,
                    color: selectedColor,
                    description: descController.text.trim().isEmpty ? null : descController.text.trim(),
                  );
                } else {
                  final updated = book.copyWith(
                    name: name,
                    iconName: selectedIcon,
                    color: selectedColor,
                    description: descController.text.trim().isEmpty ? null : descController.text.trim(),
                    updatedAt: DateTime.now(),
                  );
                  await provider.updateAccountBook(updated);
                }

                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(book == null ? '账本创建成功' : '账本更新成功')),
                  );
                }
              },
              child: const Text('保存'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEncryptDialog(AccountBook book) {
    final passwordController = TextEditingController();
    bool isEncrypted = book.isEncrypted;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('账本加密'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                title: const Text('启用加密'),
                value: isEncrypted,
                onChanged: (v) => setState(() => isEncrypted = v),
              ),
              if (isEncrypted) ...[
                const SizedBox(height: 8),
                TextField(
                  controller: passwordController,
                  decoration: const InputDecoration(
                    labelText: '加密密码',
                    hintText: '4位数字或6-12位字母+数字',
                  ),
                  obscureText: true,
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            ElevatedButton(
              onPressed: () async {
                await context.read<AccountBookProvider>().setAccountBookEncryption(
                  book.id,
                  isEncrypted,
                  isEncrypted ? passwordController.text : null,
                );
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('加密设置已更新')),
                  );
                }
              },
              child: const Text('保存'),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmDialog(AccountBook book) {
    bool deleteRecords = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('删除账本'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('确定要删除账本「${book.name}」吗？'),
              const SizedBox(height: 16),
              CheckboxListTile(
                title: const Text('同时删除该账本下的所有记录'),
                value: deleteRecords,
                onChanged: (v) => setState(() => deleteRecords = v ?? false),
              ),
              if (!deleteRecords)
                const Text(
                  '不删除记录时，记录将迁移到默认账本',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.expense),
              onPressed: () async {
                try {
                  await context.read<AccountBookProvider>().deleteAccountBook(
                    book.id,
                    deleteRecords: deleteRecords,
                  );
                  if (mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('账本已删除')),
                    );
                  }
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(e.toString())),
                  );
                }
              },
              child: const Text('删除', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}
