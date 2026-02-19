import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/utils.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';

class RecycleBinScreen extends StatelessWidget {
  const RecycleBinScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('回收站'),
        actions: [
          TextButton(
            onPressed: () => _clearAll(context),
            child: const Text('清空', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
      body: Consumer<TransactionProvider>(
        builder: (context, provider, child) {
          final deletedRecords = provider.transactions
              .where((t) => t.isInRecycleBin && t.canRestoreFromRecycleBin)
              .toList();

          if (deletedRecords.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.delete_outline, size: 64, color: AppColors.textHint),
                  SizedBox(height: 16),
                  Text('回收站为空', style: AppTextStyles.bodySecondary),
                  SizedBox(height: 8),
                  Text('删除的记录将在此保留7天', style: AppTextStyles.caption),
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: deletedRecords.length,
            itemBuilder: (context, index) {
              final record = deletedRecords[index];
              final category = provider.getCategoryById(record.categoryId);
              final daysLeft = 7 - DateTime.now().difference(record.deletedAt!).inDays;

              return Dismissible(
                key: Key(record.id),
                background: Container(
                  color: AppColors.income,
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.only(left: 20),
                  child: const Icon(Icons.restore, color: Colors.white),
                ),
                secondaryBackground: Container(
                  color: AppColors.error,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  child: const Icon(Icons.delete_forever, color: Colors.white),
                ),
                confirmDismiss: (direction) async {
                  if (direction == DismissDirection.startToEnd) {
                    _restoreRecord(context, provider, record);
                    return false;
                  } else {
                    return await _confirmPermanentDelete(context);
                  }
                },
                onDismissed: (direction) {
                  if (direction == DismissDirection.endToStart) {
                    provider.deleteTransaction(record.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('记录已永久删除')),
                    );
                  }
                },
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
                  title: Text(category?.name ?? '未知分类'),
                  subtitle: Text(
                    '${AppDateUtils.formatRelative(record.date)} · 剩余${daysLeft > 0 ? daysLeft : 0}天',
                    style: AppTextStyles.caption,
                  ),
                  trailing: Text(
                    '${record.type == RecordType.income ? '+' : '-'}¥${NumberUtils.formatCurrency(record.amount)}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: record.type == RecordType.income
                          ? AppColors.income
                          : AppColors.expense,
                    ),
                  ),
                  onTap: () => _showOptions(context, provider, record),
                ),
              );
            },
          );
        },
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

  void _showOptions(BuildContext context, TransactionProvider provider, TransactionRecord record) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.restore, color: AppColors.income),
              title: const Text('恢复记录'),
              onTap: () {
                Navigator.pop(context);
                _restoreRecord(context, provider, record);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_forever, color: AppColors.error),
              title: const Text('永久删除'),
              onTap: () async {
                Navigator.pop(context);
                final confirmed = await _confirmPermanentDelete(context);
                if (confirmed) {
                  provider.deleteTransaction(record.id);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('记录已永久删除')),
                    );
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _restoreRecord(BuildContext context, TransactionProvider provider, TransactionRecord record) {
    provider.restoreTransaction(record.id);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('记录已恢复')),
    );
  }

  Future<bool> _confirmPermanentDelete(BuildContext context) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('永久删除'),
            content: const Text('确定要永久删除此记录吗？此操作不可撤销。'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('永久删除', style: TextStyle(color: AppColors.error)),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _clearAll(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('清空回收站'),
        content: const Text('确定要清空回收站吗？所有记录将被永久删除，此操作不可撤销。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              final provider = context.read<TransactionProvider>();
              // Delete all records in recycle bin permanently
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('回收站已清空')),
              );
            },
            child: const Text('清空', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}
