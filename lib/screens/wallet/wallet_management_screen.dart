import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/theme.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';

class WalletManagementScreen extends StatefulWidget {
  const WalletManagementScreen({super.key});

  @override
  State<WalletManagementScreen> createState() => _WalletManagementScreenState();
}

class _WalletManagementScreenState extends State<WalletManagementScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<WalletProvider>().loadData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('钱包管理'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showAddEditDialog(),
          ),
        ],
      ),
      body: Consumer<WalletProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.allWallets.isEmpty) {
            return const Center(child: Text('暂无钱包'));
          }

          return Column(
            children: [
              _buildTotalBalanceCard(provider),
              Expanded(
                child: ReorderableListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: provider.allWallets.length,
                  onReorder: (oldIndex, newIndex) {
                    provider.reorderWallets(oldIndex, newIndex);
                  },
                  itemBuilder: (context, index) {
                    final wallet = provider.allWallets[index];
                    return _buildWalletCard(wallet, provider, index);
                  },
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddEditDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildTotalBalanceCard(WalletProvider provider) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primary.withValues(alpha: 0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('总资产', style: TextStyle(color: Colors.white70, fontSize: 14)),
          const SizedBox(height: 8),
          Text(
            '¥${provider.totalBalance.toStringAsFixed(2)}',
            style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              TextButton.icon(
                onPressed: () => _showTransferDialog(),
                icon: const Icon(Icons.swap_horiz, color: Colors.white),
                label: const Text('转账', style: TextStyle(color: Colors.white)),
              ),
              const SizedBox(width: 16),
              TextButton.icon(
                onPressed: () => _showAdjustBalanceDialog(),
                icon: const Icon(Icons.edit, color: Colors.white),
                label: const Text('调整余额', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWalletCard(Wallet wallet, WalletProvider provider, int index) {
    final isDefault = wallet.id == provider.defaultWallet?.id;
    
    return Card(
      key: ValueKey(wallet.id),
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: wallet.colorValue.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(wallet.icon, color: wallet.colorValue),
        ),
        title: Row(
          children: [
            Text(wallet.name),
            if (isDefault)
              Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text('默认', style: TextStyle(fontSize: 10)),
              ),
            if (wallet.isHidden)
              Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text('已隐藏', style: TextStyle(fontSize: 10)),
              ),
          ],
        ),
        subtitle: Text(
          '余额: ¥${wallet.currentBalance.toStringAsFixed(2)}',
          style: AppTextStyles.bodySecondary.copyWith(
            color: wallet.currentBalance >= 0 ? AppColors.income : AppColors.expense,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PopupMenuButton<String>(
              onSelected: (value) => _handleMenuAction(value, wallet),
              itemBuilder: (context) => [
                const PopupMenuItem(value: 'edit', child: Text('编辑')),
                if (!wallet.isDefault) ...[
                  if (!wallet.isHidden)
                    const PopupMenuItem(value: 'hide', child: Text('隐藏')),
                  if (wallet.isHidden)
                    const PopupMenuItem(value: 'show', child: Text('显示')),
                  const PopupMenuItem(value: 'setDefault', child: Text('设为默认')),
                  const PopupMenuItem(value: 'delete', child: Text('删除')),
                ],
              ],
            ),
          ],
        ),
        onTap: () => _showWalletDetail(wallet),
      ),
    );
  }

  void _handleMenuAction(String action, Wallet wallet) {
    final provider = context.read<WalletProvider>();
    
    switch (action) {
      case 'edit':
        _showAddEditDialog(wallet: wallet);
        break;
      case 'hide':
        provider.hideWallet(wallet.id);
        break;
      case 'show':
        provider.showWallet(wallet.id);
        break;
      case 'setDefault':
        provider.setDefaultWallet(wallet.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${wallet.name} 已设为默认钱包')),
        );
        break;
      case 'delete':
        _showDeleteConfirmDialog(wallet);
        break;
    }
  }

  void _showWalletDetail(Wallet wallet) async {
    final stats = await context.read<WalletProvider>().getWalletStats(wallet.id);
    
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
                        color: wallet.colorValue.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(wallet.icon, color: wallet.colorValue, size: 32),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(wallet.name, style: AppTextStyles.heading2),
                          Text(
                            '当前余额: ¥${wallet.currentBalance.toStringAsFixed(2)}',
                            style: AppTextStyles.bodySecondary.copyWith(
                              color: wallet.currentBalance >= 0 ? AppColors.income : AppColors.expense,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    _buildStatCard('本月收入', '¥${stats['income'].toStringAsFixed(2)}', AppColors.income),
                    const SizedBox(width: 12),
                    _buildStatCard('本月支出', '¥${stats['expense'].toStringAsFixed(2)}', AppColors.expense),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildStatCard('本月结余', '¥${stats['balance'].toStringAsFixed(2)}', AppColors.primary),
                    const SizedBox(width: 12),
                    _buildStatCard('记录数', '${stats['count']}笔', AppColors.secondary),
                  ],
                ),
                const Spacer(),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          _showTransferDialog(fromWalletId: wallet.id);
                        },
                        icon: const Icon(Icons.swap_horiz),
                        label: const Text('转账'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          _showAdjustBalanceDialog(wallet: wallet);
                        },
                        icon: const Icon(Icons.edit),
                        label: const Text('调整余额'),
                      ),
                    ),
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

  void _showAddEditDialog({Wallet? wallet}) {
    final nameController = TextEditingController(text: wallet?.name ?? '');
    final balanceController = TextEditingController(text: wallet?.initialBalance.toString() ?? '0');
    final descController = TextEditingController(text: wallet?.description ?? '');
    final passwordController = TextEditingController();
    String selectedIcon = wallet?.iconName ?? 'account_balance_wallet';
    int selectedColor = wallet?.color ?? 0xFF4CAF50;
    bool isEncrypted = wallet?.isEncrypted ?? false;

    final icons = ['payments', 'account_balance', 'account_balance_wallet', 'credit_card', 'savings', 'phone_android', 'local_atm', 'attach_money', 'currency_exchange', 'wallet', 'payment', 'receipt_long', 'loyalty', 'card_membership', 'local_mall', 'store', 'business', 'apartment', 'flight_takeoff', 'chat'];
    final colors = [0xFF4CAF50, 0xFF2196F3, 0xFFFF9800, 0xFFE91E63, 0xFF9C27B0, 0xFF00BCD4, 0xFFFF5722, 0xFF795548];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: AppColors.background,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(wallet == null ? '新建钱包' : '编辑钱包'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  decoration: NeuStyles.concave(radius: 12),
                  child: TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: '钱包名称',
                      hintText: '最多10个字符',
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                    maxLength: 10,
                  ),
                ),
                if (wallet == null) ...[
                  const SizedBox(height: 12),
                  Container(
                    decoration: NeuStyles.concave(radius: 12),
                    child: TextField(
                      controller: balanceController,
                      decoration: const InputDecoration(
                        labelText: '初始余额',
                        prefixText: '¥',
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                const Text('选择图标', style: AppTextStyles.body),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: NeuStyles.convex(radius: 12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: icons.take(15).map((icon) {
                      final isSelected = selectedIcon == icon;
                      final iconData = {
                        'payments': Icons.payments,
                        'account_balance': Icons.account_balance,
                        'account_balance_wallet': Icons.account_balance_wallet,
                        'credit_card': Icons.credit_card,
                        'savings': Icons.savings,
                        'phone_android': Icons.phone_android,
                        'local_atm': Icons.local_atm,
                        'attach_money': Icons.attach_money,
                        'currency_exchange': Icons.currency_exchange,
                        'wallet': Icons.wallet,
                        'payment': Icons.payment,
                        'receipt_long': Icons.receipt_long,
                        'loyalty': Icons.loyalty,
                        'card_membership': Icons.card_membership,
                        'local_mall': Icons.local_mall,
                      }[icon] ?? Icons.account_balance_wallet;
                      
                      return GestureDetector(
                        onTap: () => setState(() => selectedIcon = icon),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: isSelected
                              ? NeuStyles.pressed(radius: 8)
                              : NeuStyles.convex(radius: 8),
                          child: Icon(iconData, color: isSelected ? AppColors.primary : AppColors.textSecondary, size: 20),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('选择颜色', style: AppTextStyles.body),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: NeuStyles.convex(radius: 12),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: colors.map((color) {
                      final isSelected = selectedColor == color;
                      return GestureDetector(
                        onTap: () => setState(() => selectedColor = color),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: isSelected
                              ? NeuStyles.pressed(radius: 16)
                              : NeuStyles.circle(),
                          child: Container(
                            margin: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Color(color),
                              shape: BoxShape.circle,
                            ),
                            child: isSelected ? const Icon(Icons.check, color: Colors.white, size: 16) : null,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: NeuStyles.convex(radius: 12),
                  child: SwitchListTile(
                    title: const Text('加密钱包'),
                    subtitle: const Text('查看余额需输入密码'),
                    value: isEncrypted,
                    onChanged: (value) => setState(() => isEncrypted = value),
                  ),
                ),
                if (isEncrypted) ...[
                  const SizedBox(height: 12),
                  Container(
                    decoration: NeuStyles.concave(radius: 12),
                    child: TextField(
                      controller: passwordController,
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      decoration: const InputDecoration(
                        labelText: '设置6位数字密码',
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Container(
                  decoration: NeuStyles.concave(radius: 12),
                  child: TextField(
                    controller: descController,
                    decoration: const InputDecoration(
                      labelText: '钱包描述（可选）',
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                    maxLines: 2,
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
                final name = nameController.text.trim();
                if (name.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('请输入钱包名称')),
                  );
                  return;
                }

                if (isEncrypted && passwordController.text.length != 6) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('请输入6位数字密码')),
                  );
                  return;
                }

                final provider = context.read<WalletProvider>();
                
                if (wallet == null) {
                  await provider.createWallet(
                    name: name,
                    iconName: selectedIcon,
                    color: selectedColor,
                    initialBalance: double.tryParse(balanceController.text) ?? 0,
                    description: descController.text.trim().isEmpty ? null : descController.text.trim(),
                    isEncrypted: isEncrypted,
                    encryptedPassword: isEncrypted ? passwordController.text : null,
                  );
                } else {
                  final updated = wallet.copyWith(
                    name: name,
                    iconName: selectedIcon,
                    color: selectedColor,
                    description: descController.text.trim().isEmpty ? null : descController.text.trim(),
                    isEncrypted: isEncrypted,
                    encryptedPassword: isEncrypted ? passwordController.text : null,
                    updatedAt: DateTime.now(),
                  );
                  await provider.updateWallet(updated);
                }

                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(wallet == null ? '钱包创建成功' : '钱包更新成功')),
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

  void _showTransferDialog({String? fromWalletId}) {
    final provider = context.read<WalletProvider>();
    final wallets = provider.allWallets;
    
    String? fromWallet = fromWalletId ?? (wallets.isNotEmpty ? wallets.first.id : null);
    String? toWallet;
    final amountController = TextEditingController();
    final noteController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('钱包转账'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<String>(
                value: fromWallet,
                decoration: const InputDecoration(labelText: '转出钱包'),
                items: wallets.map((w) => DropdownMenuItem(
                  value: w.id,
                  child: Text(w.name),
                )).toList(),
                onChanged: (v) => setState(() => fromWallet = v),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: toWallet,
                decoration: const InputDecoration(labelText: '转入钱包'),
                items: wallets.where((w) => w.id != fromWallet).map((w) => DropdownMenuItem(
                  value: w.id,
                  child: Text(w.name),
                )).toList(),
                onChanged: (v) => setState(() => toWallet = v),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: amountController,
                decoration: const InputDecoration(
                  labelText: '转账金额',
                  prefixText: '¥',
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: noteController,
                decoration: const InputDecoration(
                  labelText: '备注（可选）',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (fromWallet == null || toWallet == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('请选择转出和转入钱包')),
                  );
                  return;
                }
                
                final amount = double.tryParse(amountController.text);
                if (amount == null || amount <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('请输入有效金额')),
                  );
                  return;
                }

                try {
                  await provider.transferBetweenWallets(
                    fromWalletId: fromWallet!,
                    toWalletId: toWallet!,
                    amount: amount,
                    note: noteController.text.trim().isEmpty ? null : noteController.text.trim(),
                  );
                  if (mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('转账成功')),
                    );
                  }
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(e.toString())),
                  );
                }
              },
              child: const Text('确认转账'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAdjustBalanceDialog({Wallet? wallet}) {
    final provider = context.read<WalletProvider>();
    final wallets = wallet != null ? [wallet] : provider.allWallets;
    
    String? selectedWalletId = wallet?.id ?? (wallets.isNotEmpty ? wallets.first.id : null);
    final balanceController = TextEditingController(text: wallet?.currentBalance.toString() ?? '');
    final reasonController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('调整余额'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (wallet == null)
                DropdownButtonFormField<String>(
                  value: selectedWalletId,
                  decoration: const InputDecoration(labelText: '选择钱包'),
                  items: wallets.map((w) => DropdownMenuItem(
                    value: w.id,
                    child: Text(w.name),
                  )).toList(),
                  onChanged: (v) => setState(() => selectedWalletId = v),
                )
              else
                Text('钱包: ${wallet.name}', style: AppTextStyles.heading3),
              const SizedBox(height: 16),
              TextField(
                controller: balanceController,
                decoration: const InputDecoration(
                  labelText: '新余额',
                  prefixText: '¥',
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: reasonController,
                decoration: const InputDecoration(
                  labelText: '调整原因（可选）',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (selectedWalletId == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('请选择钱包')),
                  );
                  return;
                }
                
                final newBalance = double.tryParse(balanceController.text);
                if (newBalance == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('请输入有效余额')),
                  );
                  return;
                }

                await provider.adjustBalance(
                  selectedWalletId!,
                  newBalance,
                  reasonController.text.trim(),
                );
                
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('余额已调整')),
                  );
                }
              },
              child: const Text('确认'),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmDialog(Wallet wallet) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除钱包'),
        content: Text('确定要删除钱包「${wallet.name}」吗？\n删除后，该钱包相关的收支记录仍保留，仅解除关联。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.expense),
            onPressed: () async {
              try {
                await context.read<WalletProvider>().deleteWallet(wallet.id);
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('钱包已删除')),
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
    );
  }
}
