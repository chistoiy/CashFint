import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/utils.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../services/database_service.dart';

enum RecordMode { expense, income, transfer }

class AddRecordScreen extends StatefulWidget {
  final TransactionRecord? existingRecord;
  final RecordMode initialMode;

  const AddRecordScreen({super.key, this.existingRecord, this.initialMode = RecordMode.expense});

  @override
  State<AddRecordScreen> createState() => _AddRecordScreenState();
}

class _AddRecordScreenState extends State<AddRecordScreen>
    with SingleTickerProviderStateMixin {
  late RecordMode _currentMode;
  String _amountDisplay = '0';
  final _noteController = TextEditingController();
  final _categorySearchController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  String? _selectedCategoryId;
  List<String> _selectedTagIds = [];
  String? _photoPath;
  String? _selectedAccountBookId;
  String? _selectedWalletId;
  String? _transferToWalletId;
  bool _showNumpad = true;
  bool _showCategorySearch = false;
  bool _showMoreOptions = false;
  
  bool _isRecurring = false;
  RecurrenceType _recurrenceType = RecurrenceType.monthly;
  int _recurrenceInterval = 1;
  DateTime? _recurrenceEndDate;
  
  List<double> _quickAmounts = [50, 100, 200, 500];
  String? _draftId;
  bool _hasDraft = false;

  bool get isEditing => widget.existingRecord != null;
  double get _amount => double.tryParse(_amountDisplay.replaceAll(',', '')) ?? 0;

  @override
  void initState() {
    super.initState();
    _currentMode = widget.initialMode;
    _loadQuickAmounts();
    _checkDraft();
    
    if (isEditing) {
      _amountDisplay = widget.existingRecord!.amount.toStringAsFixed(2);
      _noteController.text = widget.existingRecord!.note ?? '';
      _selectedDate = widget.existingRecord!.date;
      _selectedCategoryId = widget.existingRecord!.categoryId;
      _selectedTagIds = widget.existingRecord!.tagIds;
      _photoPath = widget.existingRecord!.photoPath;
      _selectedAccountBookId = widget.existingRecord!.accountBookId;
      _selectedWalletId = widget.existingRecord!.walletId;
      _currentMode = widget.existingRecord!.type == RecordType.income 
          ? RecordMode.income 
          : RecordMode.expense;
    }
    
    _initDefaults();
  }

  Future<void> _loadQuickAmounts() async {
    final prefs = await SharedPreferences.getInstance();
    final amounts = prefs.getStringList('quick_amounts') 
        ?? ['50', '100', '200', '500'];
    setState(() {
      _quickAmounts = amounts.map((e) => double.tryParse(e) ?? 0).toList();
    });
  }

  Future<void> _checkDraft() async {
    final prefs = await SharedPreferences.getInstance();
    _draftId = prefs.getString('draft_id');
    if (_draftId != null) {
      setState(() => _hasDraft = true);
    }
  }

  void _initDefaults() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final walletProvider = context.read<WalletProvider>();
      final accountBookProvider = context.read<AccountBookProvider>();
      
      if (_selectedAccountBookId == null && accountBookProvider.currentAccountBook != null) {
        _selectedAccountBookId = accountBookProvider.currentAccountBook!.id;
      }
      if (_selectedWalletId == null && walletProvider.defaultWallet != null) {
        _selectedWalletId = walletProvider.defaultWallet!.id;
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _noteController.dispose();
    _categorySearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        appBar: _buildAppBar(),
        body: Column(
          children: [
            _buildModeSelector(),
            _buildAmountSection(),
            if (_showNumpad) _buildNumpad(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildCategoryGrid(),
                    const SizedBox(height: 16),
                    _buildWalletSelector(),
                    const SizedBox(height: 16),
                    _buildMoreOptions(),
                  ],
                ),
              ),
            ),
            _buildBottomBar(),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    String title;
    switch (_currentMode) {
      case RecordMode.expense:
        title = '记支出';
        break;
      case RecordMode.income:
        title = '记收入';
        break;
      case RecordMode.transfer:
        title = '记转账';
        break;
    }
    
    return AppBar(
      title: Text(isEditing ? '编辑记录' : title),
      leading: IconButton(
        icon: const Icon(Icons.close),
        onPressed: () async {
          if (await _onWillPop()) {
            Navigator.pop(context);
          }
        },
      ),
      actions: [
        if (isEditing)
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: _deleteRecord,
          ),
        IconButton(
          icon: const Icon(Icons.help_outline),
          onPressed: _showHelp,
        ),
      ],
    );
  }

  Future<bool> _onWillPop() async {
    if (_amount > 0 || _selectedCategoryId != null || _noteController.text.isNotEmpty) {
      final result = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: AppColors.background,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('放弃当前编辑？'),
          content: const Text('当前有未保存的内容，是否保存为草稿？'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, 'discard'),
              child: const Text('放弃'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, 'draft'),
              child: const Text('保存草稿'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, 'cancel'),
              child: const Text('继续编辑'),
            ),
          ],
        ),
      );
      
      if (result == 'discard') {
        return true;
      } else if (result == 'draft') {
        await _saveDraft();
        return true;
      }
      return false;
    }
    return true;
  }

  Future<void> _saveDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('draft_amount', _amountDisplay);
      await prefs.setString('draft_note', _noteController.text);
      await prefs.setString('draft_category', _selectedCategoryId ?? '');
      await prefs.setString('draft_mode', _currentMode.index.toString());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('草稿已保存'), duration: Duration(seconds: 2)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('草稿保存失败: $e'), duration: const Duration(seconds: 2)),
        );
      }
    }
  }

  void _showHelp() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('操作指引'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('1. 输入金额后选择分类'),
            SizedBox(height: 8),
            Text('2. 可选择钱包和添加备注'),
            SizedBox(height: 8),
            Text('3. 点击保存完成记账'),
            SizedBox(height: 8),
            Text('提示：长按保存按钮可快速继续记账'),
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

  Widget _buildModeSelector() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: NeuStyles.concave(radius: 12),
      child: Row(
        children: [
          _buildModeItem('支出', RecordMode.expense, AppColors.expense),
          _buildModeItem('收入', RecordMode.income, AppColors.income),
          _buildModeItem('转账', RecordMode.transfer, AppColors.info),
        ],
      ),
    );
  }

  Widget _buildModeItem(String label, RecordMode mode, Color color) {
    final isSelected = _currentMode == mode;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() {
          _currentMode = mode;
          _selectedCategoryId = null;
        }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.all(4),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: isSelected
              ? NeuStyles.pressed(radius: 10)
              : null,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isSelected ? color : AppColors.textSecondary,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              fontSize: 15,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAmountSection() {
    final color = _getTypeColor();
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: NeuStyles.convex(radius: 0),
      child: Column(
        children: [
          GestureDetector(
            onTap: () => setState(() => _showNumpad = !_showNumpad),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '¥',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _amountDisplay == '0' ? '0.00' : _formatAmount(_amountDisplay),
                      style: TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    decoration: NeuStyles.circle(),
                    child: IconButton(
                      icon: Icon(
                        Icons.mic,
                        color: AppColors.textSecondary,
                      ),
                      onPressed: _showVoiceInput,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_amount > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: NeuStyles.concave(radius: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.text_fields, size: 14, color: AppColors.textSecondary),
                  const SizedBox(width: 4),
                  Text(
                    _amountToChinese(_amount),
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          _buildQuickAmounts(),
        ],
      ),
    );
  }

  Color _getTypeColor() {
    switch (_currentMode) {
      case RecordMode.expense:
        return AppColors.expense;
      case RecordMode.income:
        return AppColors.income;
      case RecordMode.transfer:
        return AppColors.info;
    }
  }

  Widget _buildQuickAmounts() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: _quickAmounts.map((amount) {
        return GestureDetector(
          onTap: () => setState(() => _amountDisplay = amount.toStringAsFixed(0)),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: NeuStyles.convex(radius: 20),
            child: Text(
              '¥${amount.toInt()}',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ),
        );
      }).toList(),
    );
  }

  String _amountToChinese(double amount) {
    const digits = ['零', '壹', '贰', '叁', '肆', '伍', '陆', '柒', '捌', '玖'];
    const units = ['', '拾', '佰', '仟'];
    const bigUnits = ['', '万', '亿'];
    
    if (amount == 0) return '零元整';
    
    int intPart = amount.truncate();
    int decPart = ((amount - intPart) * 100).round();
    
    String result = '';
    
    if (intPart > 0) {
      List<String> parts = [];
      int unitIndex = 0;
      
      while (intPart > 0) {
        int section = intPart % 10000;
        String sectionStr = '';
        int pos = 0;
        
        while (section > 0) {
          int digit = section % 10;
          if (digit > 0) {
            sectionStr = digits[digit] + units[pos] + sectionStr;
          } else if (sectionStr.isNotEmpty && !sectionStr.startsWith('零')) {
            sectionStr = '零' + sectionStr;
          }
          section ~/= 10;
          pos++;
        }
        
        if (sectionStr.isNotEmpty) {
          parts.insert(0, sectionStr + bigUnits[unitIndex]);
        }
        intPart ~/= 10000;
        unitIndex++;
      }
      
      result = parts.join('');
      result += '元';
    }
    
    if (decPart > 0) {
      int jiao = decPart ~/ 10;
      int fen = decPart % 10;
      
      if (jiao > 0) result += digits[jiao] + '角';
      if (fen > 0) result += digits[fen] + '分';
    } else {
      result += '整';
    }
    
    return result;
  }

  Widget _buildNumpad() {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: NeuStyles.convex(radius: 0),
      child: Column(
        children: [
          Row(
            children: [
              _buildNumpadButton('7'),
              _buildNumpadButton('8'),
              _buildNumpadButton('9'),
              _buildNumpadButton('今天', isAction: true, onTap: _setToday),
            ],
          ),
          Row(
            children: [
              _buildNumpadButton('4'),
              _buildNumpadButton('5'),
              _buildNumpadButton('6'),
              _buildNumpadButton('昨天', isAction: true, onTap: _setYesterday),
            ],
          ),
          Row(
            children: [
              _buildNumpadButton('1'),
              _buildNumpadButton('2'),
              _buildNumpadButton('3'),
              _buildNumpadButton('清除', isAction: true, onTap: _clearAmount),
            ],
          ),
          Row(
            children: [
              _buildNumpadButton('0'),
              _buildNumpadButton('.'),
              _buildNumpadButton('', icon: Icons.backspace_outlined, onTap: _backspace),
              _buildNumpadButton('完成', isAction: true, isConfirm: true, onTap: _confirmAmount),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNumpadButton(String label, {IconData? icon, bool isAction = false, bool isConfirm = false, VoidCallback? onTap}) {
    final color = _getTypeColor();
    
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap ?? () => _onNumpadPress(label),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 52,
              decoration: isConfirm
                  ? NeuStyles.pressed(radius: 12)
                  : NeuStyles.convex(radius: 12),
              child: Center(
                child: icon != null
                    ? Icon(icon, size: 22, color: isConfirm ? Colors.white : color)
                    : Text(
                        label,
                        style: TextStyle(
                          fontSize: isAction ? 14 : 22,
                          fontWeight: FontWeight.w600,
                          color: isConfirm ? Colors.white : (isAction ? color : AppColors.textPrimary),
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _onNumpadPress(String value) {
    if (value == '.' && _amountDisplay.contains('.')) return;
    
    if (_amountDisplay == '0' && value != '.') {
      _amountDisplay = value;
    } else {
      if (_amountDisplay.contains('.')) {
        final parts = _amountDisplay.split('.');
        if (parts[1].length >= 2) return;
      }
      _amountDisplay += value;
    }
    
    if (_amountDisplay.length > 12) {
      _amountDisplay = _amountDisplay.substring(0, 12);
    }
    
    setState(() {});
  }

  void _clearAmount() => setState(() => _amountDisplay = '0');

  void _backspace() {
    if (_amountDisplay.length > 1) {
      _amountDisplay = _amountDisplay.substring(0, _amountDisplay.length - 1);
    } else {
      _amountDisplay = '0';
    }
    setState(() {});
  }

  void _setToday() {
    setState(() => _selectedDate = DateTime.now());
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('已设置为今天'), duration: Duration(seconds: 1)),
    );
  }

  void _setYesterday() {
    setState(() => _selectedDate = DateTime.now().subtract(const Duration(days: 1)));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('已设置为昨天'), duration: Duration(seconds: 1)),
    );
  }

  void _confirmAmount() => setState(() => _showNumpad = false);

  void _showVoiceInput() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('语音记账功能开发中...')),
    );
  }

  Widget _buildCategoryGrid() {
    return Consumer<TransactionProvider>(
      builder: (context, provider, child) {
        final categories = _currentMode == RecordMode.income
            ? provider.incomeCategories
            : (_currentMode == RecordMode.expense ? provider.expenseCategories : []);
        
        if (_currentMode == RecordMode.transfer) {
          return _buildTransferSelector();
        }
        
        final recentCategories = categories.take(6).toList();
        final displayCategories = _showCategorySearch 
            ? categories.where((c) => 
                c.name.toLowerCase().contains(_categorySearchController.text.toLowerCase())
              ).toList()
            : categories;
        
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('分类', style: AppTextStyles.subtitle),
                GestureDetector(
                  onTap: () => setState(() => _showCategorySearch = !_showCategorySearch),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: NeuStyles.convex(radius: 16),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.search, size: 16, color: AppColors.textSecondary),
                        const SizedBox(width: 4),
                        Text('搜索', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (_showCategorySearch) ...[
              const SizedBox(height: 8),
              Container(
                decoration: NeuStyles.concave(radius: 10),
                child: TextField(
                  controller: _categorySearchController,
                  decoration: const InputDecoration(
                    hintText: '搜索分类',
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    isDense: true,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1,
              ),
              itemCount: displayCategories.length,
              itemBuilder: (context, index) {
                final category = displayCategories[index];
                final isSelected = _selectedCategoryId == category.id;
                
                return GestureDetector(
                  onTap: () => setState(() => _selectedCategoryId = category.id),
                  child: Container(
                    decoration: isSelected
                        ? NeuStyles.pressed(radius: 12)
                        : NeuStyles.convex(radius: 12),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: NeuStyles.circle(),
                          child: Icon(
                            _getCategoryIcon(category.iconName),
                            size: 18,
                            color: category.color,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          category.name,
                          style: TextStyle(
                            fontSize: 11,
                            color: isSelected ? _getTypeColor() : AppColors.textSecondary,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildTransferSelector() {
    return Consumer<WalletProvider>(
      builder: (context, walletProvider, child) {
        final wallets = walletProvider.wallets;
        
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('转出钱包', style: AppTextStyles.subtitle),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: wallets.map((wallet) {
                final isSelected = _selectedWalletId == wallet.id;
                return GestureDetector(
                  onTap: () => setState(() => _selectedWalletId = wallet.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: isSelected
                        ? NeuStyles.pressed(radius: 16)
                        : NeuStyles.convex(radius: 16),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(wallet.icon, size: 16, color: wallet.colorValue),
                        const SizedBox(width: 4),
                        Text(wallet.name, style: TextStyle(fontSize: 13)),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            const Text('转入钱包', style: AppTextStyles.subtitle),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: wallets.where((w) => w.id != _selectedWalletId).map((wallet) {
                final isSelected = _transferToWalletId == wallet.id;
                return GestureDetector(
                  onTap: () => setState(() => _transferToWalletId = wallet.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: isSelected
                        ? NeuStyles.pressed(radius: 16)
                        : NeuStyles.convex(radius: 16),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(wallet.icon, size: 16, color: wallet.colorValue),
                        const SizedBox(width: 4),
                        Text(wallet.name, style: TextStyle(fontSize: 13)),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        );
      },
    );
  }

  Widget _buildWalletSelector() {
    if (_currentMode == RecordMode.transfer) return const SizedBox.shrink();
    
    return Consumer2<AccountBookProvider, WalletProvider>(
      builder: (context, accountBookProvider, walletProvider, child) {
        final wallets = walletProvider.wallets;
        
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _currentMode == RecordMode.income ? '存入钱包' : '支出钱包',
              style: AppTextStyles.subtitle,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: wallets.map((wallet) {
                final isSelected = _selectedWalletId == wallet.id;
                return GestureDetector(
                  onTap: () => setState(() => _selectedWalletId = wallet.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: isSelected
                        ? NeuStyles.pressed(radius: 16)
                        : NeuStyles.convex(radius: 16),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(wallet.icon, size: 16, color: wallet.colorValue),
                        const SizedBox(width: 4),
                        Text(wallet.name, style: TextStyle(fontSize: 13)),
                        const SizedBox(width: 4),
                        Text(
                          '¥${wallet.currentBalance.toStringAsFixed(0)}',
                          style: TextStyle(fontSize: 11, color: AppColors.textHint),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMoreOptions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => setState(() => _showMoreOptions = !_showMoreOptions),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: NeuStyles.convex(radius: 12),
            child: Row(
              children: [
                Icon(Icons.expand_more, color: AppColors.textSecondary),
                const SizedBox(width: 8),
                Text(
                  _showMoreOptions ? '收起更多选项' : '展开更多选项',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ),
        if (_showMoreOptions) ...[
          const SizedBox(height: 16),
          _buildDateTimeSelector(),
          const SizedBox(height: 12),
          _buildNoteInput(),
          const SizedBox(height: 12),
          _buildTagSelector(),
          if (!isEditing) ...[
            const SizedBox(height: 12),
            _buildRecurringToggle(),
          ],
        ],
      ],
    );
  }

  Widget _buildDateTimeSelector() {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: _selectDateTime,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: NeuStyles.convex(radius: 10),
              child: Row(
                children: [
                  Icon(Icons.calendar_today, size: 18, color: AppColors.textSecondary),
                  const SizedBox(width: 8),
                  Text(
                    AppDateUtils.formatDateShort(_selectedDate),
                    style: AppTextStyles.body,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: GestureDetector(
            onTap: _selectTime,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: NeuStyles.convex(radius: 10),
              child: Row(
                children: [
                  Icon(Icons.access_time, size: 18, color: AppColors.textSecondary),
                  const SizedBox(width: 8),
                  Text(
                    '${_selectedDate.hour.toString().padLeft(2, '0')}:${_selectedDate.minute.toString().padLeft(2, '0')}',
                    style: AppTextStyles.body,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _selectDateTime() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = DateTime(
          picked.year, picked.month, picked.day,
          _selectedDate.hour, _selectedDate.minute,
        );
      });
    }
  }

  Future<void> _selectTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDate),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = DateTime(
          _selectedDate.year, _selectedDate.month, _selectedDate.day,
          picked.hour, picked.minute,
        );
      });
    }
  }

  Widget _buildNoteInput() {
    return Container(
      decoration: NeuStyles.concave(radius: 10),
      child: TextField(
        controller: _noteController,
        maxLength: 50,
        decoration: const InputDecoration(
          hintText: '添加备注',
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          counterText: '',
        ),
      ),
    );
  }

  Widget _buildTagSelector() {
    return Consumer<TransactionProvider>(
      builder: (context, provider, child) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('标签 (${_selectedTagIds.length}/${AppConstants.maxTagsPerRecord})', style: AppTextStyles.caption),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: provider.tags.map((tag) {
                final isSelected = _selectedTagIds.contains(tag.id);
                return FilterChip(
                  label: Text(tag.name, style: TextStyle(fontSize: 12)),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      if (selected && _selectedTagIds.length < AppConstants.maxTagsPerRecord) {
                        _selectedTagIds.add(tag.id);
                      } else {
                        _selectedTagIds.remove(tag.id);
                      }
                    });
                  },
                  selectedColor: AppColors.primary.withValues(alpha: 0.2),
                );
              }).toList(),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRecurringToggle() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: NeuStyles.convex(radius: 12),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.repeat, color: AppColors.primary, size: 20),
                  const SizedBox(width: 8),
                  const Text('重复记账', style: AppTextStyles.body),
                ],
              ),
              Switch(
                value: _isRecurring,
                onChanged: (value) => setState(() => _isRecurring = value),
                activeColor: AppColors.primary,
              ),
            ],
          ),
          if (_isRecurring) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Text('周期:', style: TextStyle(fontSize: 13)),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: NeuStyles.concave(radius: 8),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<RecurrenceType>(
                        isDense: true,
                        value: _recurrenceType,
                        isExpanded: true,
                        items: const [
                          DropdownMenuItem(value: RecurrenceType.daily, child: Text('每天')),
                          DropdownMenuItem(value: RecurrenceType.weekly, child: Text('每周')),
                          DropdownMenuItem(value: RecurrenceType.monthly, child: Text('每月')),
                          DropdownMenuItem(value: RecurrenceType.yearly, child: Text('每年')),
                        ],
                        onChanged: (value) => setState(() => _recurrenceType = value ?? RecurrenceType.monthly),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    final color = _getTypeColor();
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.background,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            _buildQuickButton(Icons.bookmark_border, '模板', _selectTemplate),
            const SizedBox(width: 8),
            _buildQuickButton(Icons.repeat, '重复', () => setState(() => _isRecurring = !_isRecurring)),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                onTap: _save,
                onLongPress: _saveAndContinue,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: NeuStyles.pressed(radius: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check, color: color),
                      const SizedBox(width: 8),
                      Text(
                        '保存',
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickButton(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: NeuStyles.convex(radius: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: AppColors.textSecondary),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 10, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }

  void _selectTemplate() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('模板功能开发中...')),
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

  String _formatAmount(String amount) {
    final parts = amount.split('.');
    String integerPart = parts[0];
    String decimalPart = parts.length > 1 ? parts[1] : '';
    
    final formatted = StringBuffer();
    int count = 0;
    for (int i = integerPart.length - 1; i >= 0; i--) {
      if (count > 0 && count % 3 == 0) {
        formatted.write(',');
      }
      formatted.write(integerPart[i]);
      count++;
    }
    
    String result = formatted.toString().split('').reversed.join();
    
    if (decimalPart.isNotEmpty) {
      result += '.$decimalPart';
    }
    
    return result;
  }

  void _save() async {
    if (!_validateInput()) return;

    if (_currentMode == RecordMode.expense && !isEditing) {
      final blocked = await _checkBudgetExceeded();
      if (blocked) return;
    }

    try {
      if (_currentMode == RecordMode.transfer) {
        await _saveTransfer();
      } else {
        final record = _createRecord();
        final provider = context.read<TransactionProvider>();
        
        if (isEditing) {
          await provider.updateTransaction(record);
        } else {
          provider.addTransaction(record);
          if (_isRecurring) await _createRecurringTransaction();
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        Navigator.pop(context, true);
      }
    } catch (e) {
      await _saveDraft();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('保存失败，已保存为草稿: $e'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  void _saveAndContinue() async {
    if (!_validateInput()) return;

    try {
      final record = _createRecord();
      context.read<TransactionProvider>().addTransaction(record);
      
      if (_isRecurring) await _createRecurringTransaction();

      setState(() {
        _amountDisplay = '0';
        _noteController.clear();
        _selectedCategoryId = null;
        _selectedTagIds = [];
        _selectedDate = DateTime.now();
        _isRecurring = false;
        _showNumpad = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('已保存，可继续记账'),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('保存失败: $e'),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _saveTransfer() async {
    final walletProvider = context.read<WalletProvider>();
    
    await walletProvider.transferBetweenWallets(
      fromWalletId: _selectedWalletId!,
      toWalletId: _transferToWalletId!,
      amount: _amount,
      note: _noteController.text.isNotEmpty ? _noteController.text : null,
    );
  }

  Future<bool> _checkBudgetExceeded() async {
    final budgetProvider = context.read<BudgetProvider>();
    final transactionProvider = context.read<TransactionProvider>();
    final now = DateTime.now();
    final budget = budgetProvider.getMonthlyBudget(now.year, now.month);
    
    if (budget == null || !budget.blockOnExceed) return false;
    
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 1);
    
    final monthExpense = transactionProvider.transactions
        .where((t) =>
            t.type == RecordType.expense &&
            t.date.isAfter(startOfMonth) &&
            t.date.isBefore(endOfMonth) &&
            !t.isDeleted)
        .fold(0.0, (sum, t) => sum + t.amount);
    
    final newTotal = monthExpense + _amount;
    
    if (newTotal > budget.amount) {
      final exceeded = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: AppColors.background,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Icon(Icons.warning, color: AppColors.warning),
              const SizedBox(width: 8),
              const Text('预算超支'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('当前月度预算: ¥${NumberUtils.formatCurrency(budget.amount)}'),
              const SizedBox(height: 8),
              Text('本月已支出: ¥${NumberUtils.formatCurrency(monthExpense)}'),
              const SizedBox(height: 8),
              Text('本次支出: ¥${NumberUtils.formatCurrency(_amount)}'),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: NeuStyles.concave(radius: 12),
                child: Text(
                  '支出后将超出预算 ¥${NumberUtils.formatCurrency(newTotal - budget.amount)}',
                  style: AppTextStyles.body.copyWith(color: AppColors.expense),
                ),
              ),
              const SizedBox(height: 16),
              const Text('是否继续记录？'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('取消'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.warning),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('继续记录'),
            ),
          ],
        ),
      );
      
      return exceeded != true;
    }
    
    return false;
  }

  void _deleteRecord() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('确认删除'),
        content: const Text('确定要删除这条记录吗？删除后可在回收站中恢复。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () {
              context.read<TransactionProvider>().deleteTransaction(widget.existingRecord!.id);
              Navigator.pop(context);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('记录已删除')),
              );
            },
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }

  bool _validateInput() {
    if (_amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入有效金额')),
      );
      return false;
    }

    if (_currentMode != RecordMode.transfer && _selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请选择分类')),
      );
      return false;
    }

    if (_currentMode == RecordMode.transfer) {
      if (_selectedWalletId == null || _transferToWalletId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('请选择转出和转入钱包')),
        );
        return false;
      }
      if (_selectedWalletId == _transferToWalletId) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('转出和转入钱包不能相同')),
        );
        return false;
      }
    }

    return true;
  }

  Future<void> _createRecurringTransaction() async {
    final now = DateTime.now();
    final accountBookProvider = context.read<AccountBookProvider>();
    final accountBookId = _selectedAccountBookId ?? accountBookProvider.currentAccountBook?.id;
    
    final recurring = RecurringTransaction(
      id: const Uuid().v4(),
      name: _noteController.text.isNotEmpty ? _noteController.text : '${_currentMode == RecordMode.expense ? '支出' : '收入'} - ${_amount}',
      type: _currentMode == RecordMode.income ? RecordType.income : RecordType.expense,
      amount: _amount,
      categoryId: _selectedCategoryId!,
      walletId: _selectedWalletId,
      accountBookId: accountBookId,
      recurrenceType: _recurrenceType,
      recurrenceInterval: _recurrenceInterval,
      startDate: _selectedDate,
      endDate: _recurrenceEndDate,
      nextOccurrence: _calculateNextOccurrence(_selectedDate),
      note: _noteController.text.isNotEmpty ? _noteController.text : null,
      tagIds: _selectedTagIds,
      isEnabled: true,
      createdAt: now,
      updatedAt: now,
    );
    
    final db = DatabaseService();
    await db.insertRecurringTransaction(recurring);
  }

  DateTime _calculateNextOccurrence(DateTime base) {
    switch (_recurrenceType) {
      case RecurrenceType.daily:
        return base.add(Duration(days: _recurrenceInterval));
      case RecurrenceType.weekly:
        return base.add(Duration(days: 7 * _recurrenceInterval));
      case RecurrenceType.monthly:
        return DateTime(base.year, base.month + _recurrenceInterval, base.day);
      case RecurrenceType.yearly:
        return DateTime(base.year + _recurrenceInterval, base.month, base.day);
    }
  }

  TransactionRecord _createRecord() {
    final now = DateTime.now();
    final accountBookProvider = context.read<AccountBookProvider>();
    final walletProvider = context.read<WalletProvider>();
    final transactionProvider = context.read<TransactionProvider>();
    
    final accountBookId = _selectedAccountBookId ?? 
        accountBookProvider.currentAccountBook?.id ?? 
        'default';
    
    final walletId = _selectedWalletId ?? 
        walletProvider.defaultWallet?.id;
    
    String categoryId = _selectedCategoryId ?? 
        widget.existingRecord?.categoryId ?? 
        '';
    
    if (categoryId.isEmpty) {
      final categories = _currentMode == RecordMode.income 
          ? transactionProvider.incomeCategories 
          : transactionProvider.expenseCategories;
      if (categories.isNotEmpty) {
        categoryId = categories.first.id;
      }
    }

    return TransactionRecord(
      id: widget.existingRecord?.id ?? const Uuid().v4(),
      type: _currentMode == RecordMode.income ? RecordType.income : RecordType.expense,
      amount: _amount,
      categoryId: categoryId,
      date: _selectedDate,
      note: _noteController.text.isEmpty ? null : _noteController.text,
      tagIds: _selectedTagIds,
      photoPath: _photoPath,
      accountBookId: accountBookId,
      walletId: walletId,
      createdAt: widget.existingRecord?.createdAt ?? now,
      updatedAt: now,
    );
  }
}
