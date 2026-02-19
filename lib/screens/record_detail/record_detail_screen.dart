import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/utils.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../add_record/add_record_screen.dart';

class RecordDetailScreen extends StatelessWidget {
  final TransactionRecord transaction;

  const RecordDetailScreen({
    super.key,
    required this.transaction,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('账单详情'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AddRecordScreen(existingRecord: transaction),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () {
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildAmountHeader(),
            _buildDetailList(context),
          ],
        ),
      ),
    );
  }

  Widget _buildAmountHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: transaction.type == RecordType.income
              ? [AppColors.income, AppColors.income.withValues(alpha: 0.8)]
              : [AppColors.expense, AppColors.expense.withValues(alpha: 0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        children: [
          Text(
            transaction.type == RecordType.income ? '收入' : '支出',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${transaction.type == RecordType.income ? '+' : '-'}¥${NumberUtils.formatCurrency(transaction.amount)}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailList(BuildContext context) {
    return Consumer<TransactionProvider>(
      builder: (context, provider, child) {
        final category = provider.getCategoryById(transaction.categoryId);
        
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _buildDetailItem(
                icon: Icons.calendar_today,
                title: '日期时间',
                value: AppDateUtils.formatDateTime(transaction.date),
              ),
              _buildDetailItem(
                icon: Icons.category,
                title: '分类',
                value: category?.name ?? '未知分类',
              ),
              if (transaction.walletId != null)
                Consumer<WalletProvider>(
                  builder: (context, walletProvider, child) {
                    final wallet = walletProvider.getWalletById(transaction.walletId!);
                    return _buildDetailItem(
                      icon: Icons.account_balance_wallet,
                      title: '钱包',
                      value: wallet?.name ?? '未知钱包',
                    );
                  },
                ),
              if (transaction.note != null && transaction.note!.isNotEmpty)
                _buildDetailItem(
                  icon: Icons.note,
                  title: '备注',
                  value: transaction.note!,
                ),
              if (transaction.tagIds.isNotEmpty)
                _buildDetailItem(
                  icon: Icons.label,
                  title: '标签',
                  value: transaction.tagIds.join(', '),
                ),
              if (transaction.hasPhoto)
                _buildDetailItem(
                  icon: Icons.photo,
                  title: '照片',
                  value: '点击查看',
                  onTap: () {
                  },
                ),
              _buildDetailItem(
                icon: Icons.access_time,
                title: '创建时间',
                value: AppDateUtils.formatDateTime(transaction.createdAt),
              ),
              _buildDetailItem(
                icon: Icons.update,
                title: '更新时间',
                value: AppDateUtils.formatDateTime(transaction.updatedAt),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetailItem({
    required IconData icon,
    required String title,
    required String value,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.caption,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: AppTextStyles.body,
                  ),
                ],
              ),
            ),
            if (onTap != null)
              const Icon(
                Icons.chevron_right,
                color: AppColors.textSecondary,
              ),
          ],
        ),
      ),
    );
  }
}
