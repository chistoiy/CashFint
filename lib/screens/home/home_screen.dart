import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/utils.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../add_record/add_record_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TransactionProvider>().loadData();
      context.read<AccountBookProvider>().loadData();
      context.read<WalletProvider>().loadData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Consumer3<TransactionProvider, AccountBookProvider, WalletProvider>(
          builder: (context, transactionProvider, accountBookProvider, walletProvider, child) {
            if (transactionProvider.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            final currentBook = accountBookProvider.currentAccountBook;
            final filteredTransactions = currentBook != null
                ? transactionProvider.transactions.where((t) => t.accountBookId == currentBook.id || t.accountBookId == null).toList()
                : transactionProvider.transactions;

            return RefreshIndicator(
              onRefresh: () async {
                await transactionProvider.loadData();
                await accountBookProvider.loadData();
                await walletProvider.loadData();
              },
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: _buildHeader(accountBookProvider),
                  ),
                  SliverToBoxAdapter(
                    child: _buildSummaryCard(transactionProvider, walletProvider, currentBook?.id, filteredTransactions),
                  ),
                  SliverToBoxAdapter(
                    child: _buildTrendChart(filteredTransactions),
                  ),
                  SliverToBoxAdapter(
                    child: _buildRecentTransactionsHeader(context),
                  ),
                  filteredTransactions.isEmpty
                      ? SliverFillRemaining(
                          child: _buildEmptyState(),
                        )
                      : SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final transaction = filteredTransactions[index];
                              return _buildTransactionItem(transaction, transactionProvider, walletProvider);
                            },
                            childCount: filteredTransactions.length > 20 ? 20 : filteredTransactions.length,
                          ),
                        ),
                ],
              ),
            );
          },
        ),
      ),
      floatingActionButton: GestureDetector(
        onLongPress: () => _showQuickAddMenu(context),
        child: Container(
          decoration: NeuStyles.floatingButton(),
          child: FloatingActionButton(
            onPressed: () => _navigateToAddRecord(context),
            backgroundColor: AppColors.background,
            elevation: 0,
            child: const Icon(Icons.add, color: AppColors.primary),
          ),
        ),
      ),
    );
  }

  void _showQuickAddMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: NeuStyles.convex(radius: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildQuickAddItem(
                      icon: Icons.remove_circle_outline,
                      label: '记支出',
                      color: AppColors.expense,
                      onTap: () {
                        Navigator.pop(context);
                        _navigateToAddRecord(context, mode: RecordMode.expense);
                      },
                    ),
                    _buildQuickAddItem(
                      icon: Icons.add_circle_outline,
                      label: '记收入',
                      color: AppColors.income,
                      onTap: () {
                        Navigator.pop(context);
                        _navigateToAddRecord(context, mode: RecordMode.income);
                      },
                    ),
                    _buildQuickAddItem(
                      icon: Icons.swap_horiz,
                      label: '记转账',
                      color: AppColors.info,
                      onTap: () {
                        Navigator.pop(context);
                        _navigateToAddRecord(context, mode: RecordMode.transfer);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickAddItem({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: NeuStyles.convex(radius: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: NeuStyles.circle(),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(height: 8),
            Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(AccountBookProvider accountBookProvider) {
    final currentBook = accountBookProvider.currentAccountBook;
    
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => _showAccountBookSelector(accountBookProvider),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: NeuStyles.chip(radius: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    currentBook?.icon ?? Icons.book,
                    size: 18,
                    color: currentBook?.colorValue ?? AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    currentBook?.name ?? '默认账本',
                    style: AppTextStyles.body.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.keyboard_arrow_down, size: 18),
                ],
              ),
            ),
          ),
          const Spacer(),
          Container(
            decoration: NeuStyles.iconButton(radius: 12),
            child: IconButton(
              icon: const Icon(Icons.search),
              onPressed: () => Navigator.pushNamed(context, '/search'),
            ),
          ),
        ],
      ),
    );
  }

  void _showAccountBookSelector(AccountBookProvider provider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('切换账本', style: AppTextStyles.heading3),
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.pushNamed(context, '/account_books');
                  },
                  child: const Text('管理'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...provider.accountBooks.map((book) {
              final isCurrent = provider.currentAccountBook?.id == book.id;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: isCurrent 
                    ? NeuStyles.pressed(radius: 12)
                    : NeuStyles.convex(radius: 12),
                child: ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: NeuStyles.circle(),
                    child: Icon(book.icon, color: book.colorValue, size: 20),
                  ),
                  title: Text(book.name),
                  subtitle: book.description != null ? Text(book.description!, style: AppTextStyles.caption) : null,
                  trailing: isCurrent
                      ? Icon(Icons.check, color: AppColors.primary)
                      : (book.isEncrypted ? Icon(Icons.lock, color: AppColors.warning, size: 20) : null),
                  onTap: () {
                    provider.switchAccountBook(book.id);
                    Navigator.pop(context);
                  },
                ),
              );
            }).toList(),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard(TransactionProvider provider, WalletProvider walletProvider, String? accountBookId, List<TransactionRecord> filteredTransactions) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    
    final todayTransactions = filteredTransactions.where((t) => 
      t.date.isAfter(today) && t.date.isBefore(tomorrow)
    ).toList();
    
    final todayIncome = todayTransactions
        .where((t) => t.type == RecordType.income)
        .fold(0.0, (sum, t) => sum + t.amount);
    
    final todayExpense = todayTransactions
        .where((t) => t.type == RecordType.expense)
        .fold(0.0, (sum, t) => sum + t.amount);
    
    final todayBalance = todayIncome - todayExpense;
    final totalBalance = walletProvider.totalBalance;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: NeuStyles.convex(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('今日概览', style: AppTextStyles.subtitle),
              Text(
                '总资产: ¥${NumberUtils.formatCurrency(totalBalance)}',
                style: AppTextStyles.caption,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '¥${NumberUtils.formatCurrency(todayBalance)}',
            style: const TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _buildSummaryItem('收入', '¥${NumberUtils.formatCurrency(todayIncome)}', AppColors.income, Icons.arrow_upward),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildSummaryItem('支出', '¥${NumberUtils.formatCurrency(todayExpense)}', AppColors.expense, Icons.arrow_downward),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, String amount, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: NeuStyles.concave(radius: 14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: NeuStyles.circle(),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTextStyles.caption),
                const SizedBox(height: 4),
                Text(amount, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrendChart(List<TransactionRecord> transactions) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: NeuStyles.convex(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('近7天趋势', style: AppTextStyles.subtitle),
              Row(
                children: [
                  _buildLegend('收入', AppColors.income),
                  const SizedBox(width: 12),
                  _buildLegend('支出', AppColors.expense),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 150,
            child: _buildLineChart(transactions),
          ),
        ],
      ),
    );
  }

  Widget _buildLegend(String label, Color color) {
    return Row(
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: AppTextStyles.caption),
      ],
    );
  }

  Widget _buildLineChart(List<TransactionRecord> transactions) {
    final now = DateTime.now();
    final spots = <FlSpot>[];
    final expenseSpots = <FlSpot>[];

    for (var i = 6; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final startOfDay = DateTime(date.year, date.month, date.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final dayIncome = transactions
          .where((t) => t.type == RecordType.income && t.date.isAfter(startOfDay) && t.date.isBefore(endOfDay))
          .fold(0.0, (sum, t) => sum + t.amount);

      final dayExpense = transactions
          .where((t) => t.type == RecordType.expense && t.date.isAfter(startOfDay) && t.date.isBefore(endOfDay))
          .fold(0.0, (sum, t) => sum + t.amount);

      spots.add(FlSpot((6 - i).toDouble(), dayIncome));
      expenseSpots.add(FlSpot((6 - i).toDouble(), dayExpense));
    }

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 100,
          getDrawingHorizontalLine: (value) => FlLine(color: AppColors.divider, strokeWidth: 1),
        ),
        titlesData: FlTitlesData(
          rightTitles: const AxisTitles(),
          topTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) => Text(
                value >= 1000 ? '${(value / 1000).toInt()}k' : value.toInt().toString(),
                style: AppTextStyles.caption,
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              getTitlesWidget: (value, meta) {
                final date = now.subtract(Duration(days: 6 - value.toInt()));
                return Text('${date.month}/${date.day}', style: AppTextStyles.caption);
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppColors.income,
            barWidth: 2,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(show: true, color: AppColors.income.withValues(alpha: 0.1)),
          ),
          LineChartBarData(
            spots: expenseSpots,
            isCurved: true,
            color: AppColors.expense,
            barWidth: 2,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(show: true, color: AppColors.expense.withValues(alpha: 0.1)),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentTransactionsHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('最近账单', style: AppTextStyles.subtitle),
          TextButton(
            onPressed: () => Navigator.pushNamed(context, '/search'),
            child: const Text('查看全部'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: NeuStyles.circle(),
            child: Icon(Icons.receipt_long, size: 48, color: AppColors.textHint),
          ),
          const SizedBox(height: 16),
          Text('暂无记账记录', style: AppTextStyles.bodySecondary),
          const SizedBox(height: 8),
          Text('点击右下角按钮开始记账', style: AppTextStyles.caption),
        ],
      ),
    );
  }

  Widget _buildTransactionItem(TransactionRecord transaction, TransactionProvider provider, WalletProvider walletProvider) {
    final category = provider.getCategoryById(transaction.categoryId);
    final wallet = transaction.walletId != null ? walletProvider.getWalletById(transaction.walletId!) : null;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: NeuStyles.convex(radius: 16),
      child: ListTile(
        leading: Container(
          width: 44,
          height: 44,
          decoration: NeuStyles.circle(),
          child: Icon(
            _getCategoryIcon(category?.iconName ?? 'more_horiz'),
            color: category?.color ?? AppColors.primary,
          ),
        ),
        title: Row(
          children: [
            Text(category?.name ?? '未知分类', style: AppTextStyles.body),
            if (wallet != null) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: NeuStyles.chip(radius: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(wallet.icon, size: 10, color: wallet.colorValue),
                    const SizedBox(width: 2),
                    Text(wallet.name, style: TextStyle(fontSize: 10, color: wallet.colorValue)),
                  ],
                ),
              ),
            ],
          ],
        ),
        subtitle: Text(
          transaction.note ?? AppDateUtils.formatRelative(transaction.date),
          style: AppTextStyles.caption,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Text(
          '${transaction.type == RecordType.income ? '+' : '-'}¥${NumberUtils.formatCurrency(transaction.amount)}',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: transaction.type == RecordType.income ? AppColors.income : AppColors.expense,
          ),
        ),
        onTap: () => _navigateToEdit(context, transaction),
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

  void _navigateToAddRecord(BuildContext context, {RecordMode mode = RecordMode.expense}) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => AddRecordScreen(initialMode: mode)),
    ).then((_) {
      context.read<TransactionProvider>().loadData();
    });
  }

  void _navigateToEdit(BuildContext context, TransactionRecord transaction) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => AddRecordScreen(existingRecord: transaction)),
    ).then((_) {
      context.read<TransactionProvider>().loadData();
    });
  }
}
